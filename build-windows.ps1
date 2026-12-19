$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
$fx = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319'
if (!(Test-Path "$fx\csc.exe")) { $fx = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319' }
if (!(Test-Path "$fx\WPF\PresentationCore.dll")) { throw 'The .NET Framework 4.8 desktop components are required.' }
$refs = @('System.dll','System.Core.dll','System.Drawing.dll','System.Windows.Forms.dll','System.Xaml.dll','WPF\WindowsBase.dll','WPF\PresentationCore.dll','WPF\PresentationFramework.dll') | ForEach-Object { "/reference:$fx\$_" }
& "$fx\csc.exe" /nologo /target:winexe /platform:anycpu /optimize+ /codepage:65001 /win32icon:DeskCat.ico /out:DeskCat.exe @refs DeskCat.cs
if ($LASTEXITCODE -ne 0) { throw 'Compilation failed.' }
$p = Start-Process -FilePath "$PSScriptRoot\DeskCat.exe" -ArgumentList '--self-test' -PassThru -Wait
if ($p.ExitCode -ne 0) {
    if (Test-Path 'DeskCat-test-error.txt') { Get-Content 'DeskCat-test-error.txt' }
    throw 'Rendering self-test failed.'
}
Write-Output 'PASS: Sesame is first. 8 cats + local photo coat, 8 actions, typing and mouse rendering.'
Compress-Archive -LiteralPath "$PSScriptRoot\DeskCat.exe" -DestinationPath "$PSScriptRoot\DeskCat-Windows.zip" -Force
