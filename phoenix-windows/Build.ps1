param([Parameter(Mandatory)][string]$OutputDirectory)
$ErrorActionPreference='Stop'
$header = @'
@echo off
setlocal DisableDelayedExpansion
set "GOLIVE_CMD=%~f0"
set "GOLIVE_CHECK="
if /i "%~1"=="--check" set "GOLIVE_CHECK=1"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -STA -Command "$ErrorActionPreference='Stop'; try { $parts=[regex]::Split([IO.File]::ReadAllText($env:GOLIVE_CMD),'(?m)^::GOLIVE_FILE:\s*([a-zA-Z0-9.]+)\r?\n'); $dir=Join-Path $env:LOCALAPPDATA 'GoLivePhoenix\1.0.0'; if($env:GOLIVE_CHECK){$dir=Join-Path $env:TEMP ('GoLiveCheck-'+[guid]::NewGuid().ToString('N'))}; [void][IO.Directory]::CreateDirectory($dir); $names=@('Phoenix.ps1','Start.ps1','golivebypass.js','Install.ps1'); if($parts.Count -ne 9){throw 'Arquivo incompleto'}; for($i=0;$i -lt 4;$i++){if($parts[1+2*$i] -cne $names[$i]){throw 'Arquivo invalido'}; [IO.File]::WriteAllText((Join-Path $dir $names[$i]),$parts[2+2*$i],(New-Object Text.UTF8Encoding($i -ne 2)))}; & (Join-Path $dir 'Install.ps1') -CheckOnly:([bool]$env:GOLIVE_CHECK) } catch {Write-Host $_.Exception.Message -ForegroundColor Red; exit 1}"
set "RESULT=%ERRORLEVEL%"
if not defined GOLIVE_CHECK pause
exit /b %RESULT%
'@
$body=$header.TrimEnd()+[Environment]::NewLine
foreach ($file in 'Phoenix.ps1','Start.ps1','golivebypass.js','Install.ps1') {
    $body += "::GOLIVE_FILE:$file" + [Environment]::NewLine
    $body += [IO.File]::ReadAllText((Join-Path $PSScriptRoot $file)).TrimEnd()+[Environment]::NewLine
}
[void][IO.Directory]::CreateDirectory($OutputDirectory)
$cmd=Join-Path $OutputDirectory 'GoLive-Phoenix-v1.0.0.cmd'
[IO.File]::WriteAllText($cmd,($body -replace '\r?\n',[Environment]::NewLine),(New-Object Text.UTF8Encoding($false)))
Get-FileHash -LiteralPath $cmd