param([switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\Phoenix.ps1"
try {
    if (!(Test-Path -LiteralPath $sunbird -PathType Leaf)) { throw 'Instale o Sunbird antes de abrir o Phoenix.' }
    $install = Resolve-Phoenix ([IO.File]::ReadAllText($location))
    if (!$install) { throw 'Pasta inválida. Execute o CMD de novo e escolha a pasta do Discord.' }
    $apps = @(Get-ClientPaths $install)
    $service = Get-GoLiveService
    if (!$service) { throw 'Serviço do WireSock ausente. Execute o instalador do GoLive Phoenix.' }
    $config = [IO.File]::ReadAllText($profileFile)
    $updated = Get-UpdatedConfig $config $apps
    if ($CheckOnly) {
        [pscustomobject]@{Phoenix=$install.App; Apps=$apps.Count; Atualizar=($updated -cne $config); WireSock=$service.State}
        return
    }
    if ($updated -cne $config) {
        $tmp = Join-Path $vpnDir ([IO.Path]::GetRandomFileName())
        try {
            [IO.File]::WriteAllText($tmp,$updated,$encoding)
            if ([IO.File]::ReadAllText($profileFile) -cne $config) { throw 'O perfil foi alterado por outro processo. Tente novamente.' }
            [IO.File]::Replace($tmp,$profileFile,[System.Management.Automation.Language.NullString]::Value)
        } finally { if ([IO.File]::Exists($tmp)) { [IO.File]::Delete($tmp) } }
    }
    if (!(Test-Path -LiteralPath $sdk -PathType Leaf)) { throw 'WireSock SDK ausente.' }
    $power = Join-Path $PSHOME 'powershell.exe'
    # O processo elevado só confere o serviço e o reinicia.
    $restart = {
        $ErrorActionPreference = 'Stop'
        $exe = Join-Path $env:ProgramW6432 'WireSock Secure Connect\sdk\wiresock-client.exe'
        $conf = Join-Path $env:LOCALAPPDATA 'GoLiveBypass\plugin-vpn\wiresock-discord.conf'
        $quote = [char]34
        $expected = [string]$quote + $exe + $quote + ' service -config ' + $quote + $conf + $quote + ' -log-level info -network-lock disabled'
        $svc = Get-CimInstance Win32_Service | Where-Object Name -eq 'wiresock-client-service'
        if (!$svc -or $svc.PathName -ine $expected) { exit 20 }
        $s = Get-Service -Name 'wiresock-client-service'
        if ($s.Status -eq 'Running') {
            Stop-Service -Name $s.Name
            $s.WaitForStatus('Stopped',[timespan]::FromSeconds(25))
        }
        Start-Service -Name $s.Name
        $s.WaitForStatus('Running',[timespan]::FromSeconds(25))
        exit 0
    }
    $cmd = ($restart.ToString().Trim() -replace '\r?\n','; ') -replace '\{\s*;','{'
    $worker = Start-Process -FilePath $power -ArgumentList ('-NoProfile -NonInteractive -Command "' + $cmd + '"') -Verb RunAs -WindowStyle Hidden -Wait -PassThru
    $after = Get-GoLiveService
    if ($worker.ExitCode -ne 0 -or $after.State -ne 'Running' -or $after.ProcessId -eq $service.ProcessId) { throw 'O WireSock não reiniciou. Confira o serviço e a autorização de administrador.' }
    $actual = [IO.File]::ReadAllText($profileFile)
    if ((Get-UpdatedConfig $actual $apps) -cne $actual) { throw 'O filtro da VPN mudou. Tente novamente.' }
    if (!(Test-Path -LiteralPath "$($install.Plugins)\golivebypass.js")) {
        [void][IO.Directory]::CreateDirectory($install.Plugins)
        Copy-Item -LiteralPath "$PSScriptRoot\golivebypass.js" -Destination $install.Plugins
    }
    Start-Process -FilePath $sunbird -WorkingDirectory (Split-Path $sunbird) -ArgumentList ('--discord "' + $install.Root + '"')
} catch {
    if ($CheckOnly) { throw }
    [void](New-Object -ComObject WScript.Shell).Popup($_.Exception.Message,45,'GoLive Phoenix',48)
    exit 1
}