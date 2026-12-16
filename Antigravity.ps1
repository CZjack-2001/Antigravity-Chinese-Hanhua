param([switch]$Restore, [switch]$DryRun)
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Import-Module "$PSHOME\Modules\Microsoft.PowerShell.Utility" -ErrorAction Stop

function Resolve-AntigravityAppDir {
  $candidates = New-Object System.Collections.Generic.List[string]

  if (-not [string]::IsNullOrWhiteSpace($env:ANTIGRAVITY_TARGET_DIR)) {
    $envDir = $env:ANTIGRAVITY_TARGET_DIR.Trim().TrimEnd('\', '/')
    if ((Split-Path -Leaf $envDir) -ieq 'resources') {
      return (Split-Path -Parent $envDir)
    } else {
      return $envDir
    }
  }

  $proc = Get-Process -Name 'Antigravity' -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($null -ne $proc) {
    try {
      if (-not [string]::IsNullOrWhiteSpace($proc.Path)) {
        $candidates.Add((Split-Path -Parent $proc.Path))
      }
    } catch {}
  }

  $candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\antigravity'))
  $candidates.Add((Join-Path $env:LOCALAPPDATA 'Programs\Antigravity'))
  if (-not [string]::IsNullOrWhiteSpace($env:ProgramFiles)) {
    $candidates.Add((Join-Path $env:ProgramFiles 'Antigravity'))
  }
  if (-not [string]::IsNullOrWhiteSpace(${env:ProgramFiles(x86)})) {
    $candidates.Add((Join-Path ${env:ProgramFiles(x86)} 'Antigravity'))
  }

  foreach ($regRoot in @(
    'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  )) {
    Get-ItemProperty -Path $regRoot -ErrorAction SilentlyContinue | Where-Object {
      $_.DisplayName -like '*Antigravity*'
    } | ForEach-Object {
      if (-not [string]::IsNullOrWhiteSpace($_.InstallLocation)) {
        $candidates.Add($_.InstallLocation.Trim().TrimEnd('\', '/'))
      } elseif (-not [string]::IsNullOrWhiteSpace($_.DisplayIcon)) {
        $iconPath = ($_.DisplayIcon -replace ',\d+$', '').Trim('"').Trim()
        if ($iconPath -like '*.exe' -and (Test-Path -LiteralPath $iconPath -PathType Leaf)) {
          $candidates.Add((Split-Path -Parent $iconPath))
        }
      }
    }
  }

  foreach ($dir in ($candidates | Select-Object -Unique)) {
    if ([string]::IsNullOrWhiteSpace($dir)) { continue }
    $asar = Join-Path $dir 'resources\app.asar'
    if (Test-Path -LiteralPath $asar -PathType Leaf) {
      return $dir
    }
  }

  return (Join-Path $env:LOCALAPPDATA 'Programs\antigravity')
}

$AppDir = Resolve-AntigravityAppDir
$ExePath = Join-Path $AppDir 'Antigravity.exe'
$ResDir = Join-Path $AppDir 'resources'
$AsarFile = Join-Path $ResDir 'app.asar'
$BakFile = Join-Path $ResDir 'app.asar.bak'
$RepoSlug = 'antigravity-cn-community/Antigravity-Chinese-Localization'
$Marker = 'Antigravity 2.0 Chinese Localization Engine'
$MaxHeaderBytes = 4 * 1024 * 1024
$MaxPkgBytes = 1024 * 1024
$Latin1 = [System.Text.Encoding]::GetEncoding(28591)
$Utf8Strict = New-Object System.Text.UTF8Encoding($false, $true)

function Write-Info([string]$Msg) {
  $ts = Get-Date -Format 'HH:mm:ss'
  Write-Host "[$ts] $Msg"
}

function Read-ExactBytes([System.IO.FileStream]$Stream, [int]$Count, [int64]$Offset) {
  if ($Offset -lt 0 -or $Count -lt 0 -or ($Offset + $Count) -gt $Stream.Length) {
    throw 'Truncated ASAR range'
  }
  $buf = New-Object byte[] $Count
  $null = $Stream.Seek($Offset, [System.IO.SeekOrigin]::Begin)
  $readTotal = 0
  while ($readTotal -lt $Count) {
    $n = $Stream.Read($buf, $readTotal, $Count - $readTotal)
    if ($n -le 0) { throw 'Unexpected EOF while reading ASAR' }
    $readTotal += $n
  }
  return ,$buf
}

function Read-AsarPackageVersion([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    return $null
  }
  $fs = $null
  try {
    $share = [System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete
    $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, $share)
    $archiveSize = $fs.Length
    if ($archiveSize -lt 16) { return $null }

    $prefix = Read-ExactBytes -Stream $fs -Count 8 -Offset 0
    $sizePickle = [System.BitConverter]::ToUInt32($prefix, 0)
    $headerSize = [System.BitConverter]::ToUInt32($prefix, 4)
    if ($sizePickle -ne 4 -or $headerSize -lt 8 -or $headerSize -gt $MaxHeaderBytes -or ($headerSize % 4) -ne 0 -or $headerSize -gt ($archiveSize - 8)) {
      return $null
    }

    $header = Read-ExactBytes -Stream $fs -Count ([int]$headerSize) -Offset 8
    $payloadSize = [System.BitConverter]::ToUInt32($header, 0)
    $jsonSize = [System.BitConverter]::ToInt32($header, 4)
    $alignedSize = 8 + [int]([Math]::Ceiling($jsonSize / 4.0) * 4)
    if ($payloadSize -ne ($headerSize - 4) -or $jsonSize -le 0 -or $jsonSize -gt ($headerSize - 8) -or $alignedSize -ne $headerSize) {
      return $null
    }

    $headerJson = $Utf8Strict.GetString($header, 8, $jsonSize)
    $tree = $headerJson | ConvertFrom-Json
    if ($null -eq $tree -or $null -eq $tree.files) { return $null }
    $pkgProp = $tree.files.PSObject.Properties['package.json']
    if ($null -eq $pkgProp -or $null -eq $pkgProp.Value) { return $null }
    $entry = $pkgProp.Value

    if ($null -ne $entry.PSObject.Properties['link'] -or $null -ne $entry.PSObject.Properties['files']) { return $null }
    if ($null -eq $entry.size -or $entry.size -lt 1 -or $entry.size -gt $MaxPkgBytes) { return $null }

    if ($entry.unpacked -eq $true) {
      $unpackedPkg = Join-Path ($Path + '.unpacked') 'package.json'
      if (-not (Test-Path -LiteralPath $unpackedPkg -PathType Leaf)) { return $null }
      $pkgText = Get-Content -LiteralPath $unpackedPkg -Raw -Encoding UTF8
    } else {
      $offset = [int64]$entry.offset
      $pos = 8 + [int64]$headerSize + $offset
      $pkgBytes = Read-ExactBytes -Stream $fs -Count ([int]$entry.size) -Offset $pos
      $pkgText = $Utf8Strict.GetString($pkgBytes)
    }

    $meta = $pkgText | ConvertFrom-Json
    if ($null -eq $meta -or [string]::IsNullOrWhiteSpace($meta.version)) { return $null }
    return $meta.version.Trim()
  } catch {
    return $null
  } finally {
    if ($null -ne $fs) { $fs.Dispose() }
  }
}

function Test-LocalizedAsar([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path) -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) {
    return $false
  }
  $fs = $null
  try {
    $share = [System.IO.FileShare]::ReadWrite -bor [System.IO.FileShare]::Delete
    $fs = New-Object System.IO.FileStream($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, $share)
    $chunkSize = 4 * 1024 * 1024
    $overlap = 128
    $buf = New-Object byte[] ($chunkSize + $overlap)
    $carry = 0
    while ($true) {
      $read = $fs.Read($buf, $carry, $chunkSize)
      if ($read -le 0) { break }
      $total = $carry + $read
      $text = $Latin1.GetString($buf, 0, $total)
      if ($text.IndexOf($Marker, [System.StringComparison]::Ordinal) -ge 0) {
        return $true
      }
      if ($total -gt $overlap) {
        [System.Array]::Copy($buf, $total - $overlap, $buf, 0, $overlap)
        $carry = $overlap
      } else {
        $carry = $total
      }
    }
    return $false
  } catch { throw } finally {
    if ($null -ne $fs) { $fs.Dispose() }
  }
}

function Get-FileSha256Hex([string]$FilePath) {
  return (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Invoke-WebText([string]$Url) {
  if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
    $raw = & curl.exe -fsSL --connect-timeout 15 --retry 1 $Url 2>$null
    if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace(($raw -join "`n"))) {
      return ($raw -join "`n")
    }
  }
  return (Invoke-WebRequest -Uri $Url -TimeoutSec 20 -UseBasicParsing -Headers @{ 'User-Agent' = 'Antigravity-CN-Updater/1.0' }).Content
}

function Resolve-ReleaseFromWeb([string]$ClientNormVer) {
  $tag = "v$ClientNormVer"
  $expandedUrl = "https://github.com/$RepoSlug/releases/expanded_assets/$tag"
  $html = $null
  try {
    $html = Invoke-WebText -Url $expandedUrl
  } catch {
    return $null
  }
  if ([string]::IsNullOrWhiteSpace($html)) { return $null }

  $asarRelPath = "/$RepoSlug/releases/download/$tag/app.asar"
  if ($html.IndexOf($asarRelPath, [System.StringComparison]::OrdinalIgnoreCase) -lt 0) {
    return $null
  }

  $sha = $null
  if ($html -match 'aria-label="Copy to clipboard digest for app\.asar"[^>]*value="sha256:([0-9a-fA-F]{64})"') {
    $sha = $Matches[1].ToLowerInvariant()
  }
  if ([string]::IsNullOrWhiteSpace($sha)) {
    $sumsUrl = "https://github.com/$RepoSlug/releases/download/$tag/SHA256SUMS.txt"
    try {
      $sumsText = Invoke-WebText -Url $sumsUrl
      foreach ($line in ($sumsText -split "`r?`n")) {
        if ($line -match '^([0-9a-fA-F]{64})\s+\*?app\.asar$') {
          $sha = $Matches[1].ToLowerInvariant()
          break
        }
      }
    } catch {}
  }

  return [PSCustomObject]@{
    TagName = $tag
    AsarUrl = "https://github.com$asarRelPath"
    Sha256  = $sha
  }
}

function Invoke-DownloadFile([string]$Url, [string]$OutPath) {
  if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
    & curl.exe -fSL --connect-timeout 15 --retry 2 -o $OutPath $Url
    if ($LASTEXITCODE -ne 0) {
      throw "curl.exe 下载失败（退出码 $LASTEXITCODE）"
    }
  } else {
    Invoke-WebRequest -Uri $Url -OutFile $OutPath -TimeoutSec 60 -UseBasicParsing
  }
}


function Get-PatchHash($version) {
  if ($version -eq '2.41.1') {
    return '7051241126d01e083a5db20bdc77cc476c0d47357424de7f18a858078fa93bcb'
  }
  try {
    $rel = Invoke-RestMethod "https://api.github.com/repos/$RepoSlug/releases/tags/v$version" -Headers @{'User-Agent'='Antigravity-ZH'} -TimeoutSec 15
    if ($rel.draft -or $rel.prerelease -or $rel.tag_name -ne "v$version") { return }
    foreach ($asset in $rel.assets) {
      if ($asset.name -eq 'app.asar' -and $asset.digest -match '^sha256:([0-9a-f]{64})$') { return $Matches[1] }
    }
  } catch { Write-Info 'GitHub API 无响应或版本未发布，尝试发布页。' }
  return (Resolve-ReleaseFromWeb $version).Sha256
}

function Assert-Closed {
  if (Get-Process -Name Antigravity -ErrorAction SilentlyContinue) {
    throw '请保存工作并完全退出 Antigravity，再双击运行。'
  }
}

function Start-Localization {
  if (!(Test-Path -LiteralPath $ExePath -PathType Leaf) -or !(Test-Path -LiteralPath $AsarFile -PathType Leaf)) {
    throw "未找到 Antigravity。自定义安装时，请把安装目录拖到批处理文件上。检查位置 $AppDir"
  }
  $originalHash = Get-FileSha256Hex $AsarFile
  $version = Read-AsarPackageVersion $AsarFile
  if ($version -notmatch '^\d+\.\d+\.\d+$') { throw '无法识别稳定版版本号，已停止。' }
  Write-Info "Antigravity $version  |  $AppDir"
  $localized = Test-LocalizedAsar $AsarFile
  if ($Restore -and !$localized) { Write-Info '未检测到社区汉化，无需还原。'; return }
  if (!$Restore -and $localized) { Write-Info '已检测到中文补丁，无需重复安装。'; return }
  if (!$DryRun) { Assert-Closed }
  $backup = "$BakFile.$version"
  if ($Restore) {
    if (!(Test-Path -LiteralPath $backup)) { $backup = $BakFile }
    if ((Read-AsarPackageVersion $backup) -ne $version -or (Test-LocalizedAsar $backup)) { throw '找不到同版本的英文备份，请使用官方安装包修复。' }
    $inputFile = $backup
    $expected = Get-FileSha256Hex $backup
    if (Test-Path -LiteralPath "$backup.sha256") {
      if ($expected -ne (Get-Content -LiteralPath "$backup.sha256" -Raw).Trim()) { throw '备份校验失败。' }
    }
    $result = '已还原英文'
  } else {
    Write-Info '正在匹配同版本的社区汉化包…'
    $expected = Get-PatchHash $version
    if ($expected -notmatch '^[a-f0-9]{64}$' -or !$expected) { throw '未找到可校验的补丁。请检查 GitHub 连接或等待社区适配。' }
    $url = "https://github.com/$RepoSlug/releases/download/v$version/app.asar"
    if ($DryRun) { Write-Info "仅检查，未下载。$url"; return }
    $cache = Join-Path $env:LOCALAPPDATA 'Antigravity-ZH'
    [IO.Directory]::CreateDirectory($cache) | Out-Null
    $inputFile = Join-Path $cache "$version.asar"
    if (!(Test-Path -LiteralPath $inputFile) -or (Get-FileSha256Hex $inputFile) -ne $expected) {
      Write-Info "下载 $url"
      Invoke-DownloadFile $url $inputFile
    }
    if ((Get-FileSha256Hex $inputFile) -ne $expected) { throw '下载文件 SHA-256 校验失败，请重试。' }
    if ((Read-AsarPackageVersion $inputFile) -ne $version -or !(Test-LocalizedAsar $inputFile)) { throw '版本或汉化标记不匹配。' }
    $result = '中文补丁安装成功'
  }
  if ($DryRun) { Write-Info '仅检查，备份可用。'; return }
  $stage = Join-Path $ResDir ([guid]::NewGuid().ToString() + '.tmp')
  $undo = "$stage.undo"
  try {
    [IO.File]::Copy($inputFile, $stage)
    if ((Get-FileSha256Hex $stage) -ne $expected) { throw '写入校验失败。' }
    Assert-Closed
    if ((Get-FileSha256Hex $AsarFile) -ne $originalHash) { throw '客户端文件已变化，请重试。' }
    if (!$Restore) {
      if (!(Test-Path -LiteralPath $backup)) { [IO.File]::Copy($AsarFile, $backup) }
      if ((Get-FileSha256Hex $backup) -ne $originalHash) { throw "已有不同的备份，已停止。$backup" }
      [IO.File]::WriteAllText("$backup.sha256", $originalHash)
    }
    [IO.File]::Replace($stage, $AsarFile, $undo)
    try {
      if ((Get-FileSha256Hex $AsarFile) -ne $expected) { throw '替换后校验失败。' }
    } catch {
      [IO.File]::Replace($undo, $AsarFile, "$stage.failed")
      throw
    }
    [IO.File]::Delete($undo)
    Write-Info "$result。请重新打开 Antigravity。"
  } finally { [IO.File]::Delete($stage) }
}

try { Start-Localization } catch { Write-Info "未完成 | $($_.Exception.Message)"; exit 1 }

