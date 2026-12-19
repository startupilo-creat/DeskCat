param([switch]$Check, [switch]$NoOpen)
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT' -or [Environment]::OSVersion.Version.Major -lt 10) { throw 'Requires Windows 10 or 11.' }
$version = '0.4.0'
$base = "https://github.com/startupilo-creat/DeskCat/releases/download/v$version"
$temp = Join-Path ([IO.Path]::GetTempPath()) ("DeskCat-" + [Guid]::NewGuid().ToString('N'))
$dest = Join-Path $env:LOCALAPPDATA "Programs\DeskCat\$version"
New-Item -ItemType Directory -Path $temp | Out-Null
try {
    $zip = Join-Path $temp 'DeskCat-Windows.zip'
    Invoke-WebRequest -UseBasicParsing "$base/SHA256SUMS.txt" -OutFile "$temp\SHA256SUMS.txt" -TimeoutSec 90
    $line = Get-Content "$temp\SHA256SUMS.txt" | Where-Object { $_ -match '^[0-9a-f]{64}  DeskCat-Windows\.zip$' }
    if (@($line).Count -ne 1) { throw 'No matching checksum.' }
    Invoke-WebRequest -UseBasicParsing "$base/DeskCat-Windows.zip" -OutFile $zip -TimeoutSec 120
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $zip).Hash -ne $line.Substring(0,64)) { throw 'Archive checksum mismatch.' }
    Expand-Archive -LiteralPath $zip -DestinationPath "$temp\app"
    $app = "$temp\app\DeskCat.exe"
    if ((Get-Item -LiteralPath $app).VersionInfo.FileVersion -ne "$version.0") { throw 'Unexpected application version.' }
    $hash = (Get-FileHash -LiteralPath $app -Algorithm SHA256).Hash
    if ($Check) { Write-Output 'DeskCat checked. No installation.'; return }
    $target = Join-Path $dest 'DeskCat.exe'
    if (!(Test-Path -LiteralPath $dest)) {
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        [IO.File]::Copy($app, $target, $false)
    }
    if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $hash) { throw 'Another file exists at the target. Nothing was replaced.' }
    Write-Output "Installed: $target"
    if (!$NoOpen) { Start-Process -FilePath $target }
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
