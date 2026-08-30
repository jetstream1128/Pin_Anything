[CmdletBinding()]
param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidatePattern('^\d+\.\d+\.\d+$')]
  [string]$Version
)

$ErrorActionPreference = "Stop"

$projectRoot = [System.IO.Path]::GetFullPath($PSScriptRoot)
$infoPath = Join-Path $projectRoot "info.json"
$releasesPath = Join-Path $projectRoot "releases"

if (-not (Test-Path -LiteralPath $infoPath -PathType Leaf)) {
  throw "info.json was not found in $projectRoot"
}

$info = Get-Content -Raw -LiteralPath $infoPath | ConvertFrom-Json
if ([string]::IsNullOrWhiteSpace($info.name)) {
  throw "The mod name is missing from info.json"
}

$info.version = $Version
$infoJson = $info | ConvertTo-Json -Depth 20
[System.IO.File]::WriteAllText(
  $infoPath,
  $infoJson + [Environment]::NewLine,
  [System.Text.UTF8Encoding]::new($false)
)

if (-not (Test-Path -LiteralPath $releasesPath)) {
  New-Item -ItemType Directory -Path $releasesPath | Out-Null
}

$releasesPath = (Resolve-Path -LiteralPath $releasesPath).Path
$archiveName = "{0}_{1}.zip" -f $info.name, $Version
$archivePath = [System.IO.Path]::GetFullPath((Join-Path $releasesPath $archiveName))
$releasePrefix = $releasesPath.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar

if (-not $archivePath.StartsWith($releasePrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
  throw "The output archive resolved outside the releases directory: $archivePath"
}

$temporaryBase = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
$temporaryRoot = Join-Path $temporaryBase ("pin-anything-build-" + [guid]::NewGuid().ToString("N"))
$packageRoot = Join-Path $temporaryRoot ("{0}_{1}" -f $info.name, $Version)
$temporaryArchive = Join-Path $temporaryRoot $archiveName

$excludedNames = @(
  ".git",
  ".vscode",
  "Modportal_screenshots",
  "releases",
  "build.ps1",
  "build.cmd",
  "work",
  "output",
  "outputs",
  "dist"
)

try {
  New-Item -ItemType Directory -Path $packageRoot | Out-Null

  Get-ChildItem -LiteralPath $projectRoot -Force | Where-Object {
    $_.Name -notin $excludedNames -and $_.Extension -ne ".zip"
  } | ForEach-Object {
    Copy-Item -LiteralPath $_.FullName -Destination $packageRoot -Recurse
  }

  Compress-Archive -LiteralPath $packageRoot -DestinationPath $temporaryArchive -CompressionLevel Optimal
  Copy-Item -LiteralPath $temporaryArchive -Destination $archivePath -Force

  Write-Host "Built: $archivePath" -ForegroundColor Green
}
finally {
  if (Test-Path -LiteralPath $temporaryRoot) {
    $resolvedTemporaryRoot = (Resolve-Path -LiteralPath $temporaryRoot).Path
    $temporaryPrefix = $temporaryBase.TrimEnd([System.IO.Path]::DirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar

    if (-not $resolvedTemporaryRoot.StartsWith($temporaryPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
      throw "Refusing to remove a temporary directory outside the system temp path: $resolvedTemporaryRoot"
    }

    Remove-Item -LiteralPath $resolvedTemporaryRoot -Recurse -Force
  }
}
