param([switch]$CheckOnly)
. "$PSScriptRoot\Phoenix.ps1"

function Select-PhoenixFolder {
    Add-Type -AssemblyName System.Windows.Forms
    $picker = New-Object System.Windows.Forms.FolderBrowserDialog
    $picker.Description = 'Selecione a pasta Discord ou a subpasta phoenix-2.x.'
    $picker.ShowNewFolderButton = $false
    try { if ($picker.ShowDialog() -eq 'OK') { return $picker.SelectedPath } }
    finally { $picker.Dispose() }
}

function Set-LaunchLink($path,$icon) {
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($path)
    $link.TargetPath = Join-Path $PSHOME 'powershell.exe'
    $link.Arguments = '-NoLogo -NoProfile -ExecutionPolicy RemoteSigned -NonInteractive -WindowStyle Hidden -File "' + $PSScriptRoot + '\Start.ps1"'
    $link.IconLocation = $icon + ',0'
    $link.WorkingDirectory = $PSScriptRoot
    $link.Description = 'GoLive Phoenix via Sunbird. Reinicia o WireSock.'
    $link.WindowStyle = 7
    $link.Save()
}

function Install-Links($install) {
    $icon = Join-Path (Split-Path (Split-Path $install.Plugins)) 'channel-icon.ico'
    if (!(Test-Path -LiteralPath $icon)) { $icon = Join-Path $install.App 'Discord.exe' }
    foreach ($folder in 'Desktop','Programs') {
        Set-LaunchLink (Join-Path ([Environment]::GetFolderPath($folder)) 'GoLive Phoenix.lnk') $icon
    }
    $pin = Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar\Discord.lnk'
    if (Test-Path -LiteralPath $pin -PathType Leaf) {
        $old = (New-Object -ComObject WScript.Shell).CreateShortcut($pin)
        if ($old.TargetPath -eq $sunbird -or $old.TargetPath -eq "$($install.Root)\Discord.exe" -or
            $old.Arguments -like '*\Start-GoLivePhoenix.ps1"*' -or $old.Arguments -like '*\GoLivePhoenix\*\Start.ps1"*') {
            if ((Read-Host 'Usar o ícone fixado do Discord para abrir o Phoenix também? [S/N]') -eq 'S') {
                $backup = Join-Path $homeDir 'Discord-original.lnk'
                if (!(Test-Path -LiteralPath $backup)) { Copy-Item -LiteralPath $pin -Destination $backup }
                Set-LaunchLink $pin $icon
            }
        }
    }
}

function Invoke-Setup {
    $auto = Find-Phoenix
    Write-Host 'GoLive Phoenix 1.0.0  |  Windows x64' -ForegroundColor Cyan
    if ($CheckOnly) {
        if (!$auto) { throw 'Phoenix não detectado.' }
        $auto | Format-List
        return
    }
    do {
        if ($auto) { Write-Host "Detectado: $($auto.App)" -ForegroundColor Green }
        else { Write-Host 'Não encontrei o Phoenix. Escolha uma pasta manualmente.' -ForegroundColor Yellow }
        Write-Host '[1] Usar detecção automática    [2] Escolher pasta    [3] Colar caminho    [0] Sair'
        $choice = Read-Host 'Escolha'
        $install = $null
        switch ($choice) {
            '0' { return }
            '1' { $install = Find-Phoenix }
            '2' { $install = Resolve-Phoenix (Select-PhoenixFolder) }
            '3' { $install = Resolve-Phoenix (Read-Host 'Pasta do Discord ou phoenix-versão') }
        }
        if (!$install) { Write-Host 'Pasta inválida ou seleção cancelada. Procure Discord\phoenix-2.x ou DiscordPhoenix\app.' -ForegroundColor Yellow }
    } until ($install)
    Write-Host "Phoenix: $($install.App)"
    Write-Host "Plugin:  $($install.Plugins)"
    if (!(Test-Path -LiteralPath $sunbird -PathType Leaf)) { throw 'Instale o Sunbird pelo projeto sunbird-tools/sunbird e tente novamente.' }
    if (!(Get-GoLiveService) -or !(Test-Path -LiteralPath $profileFile -PathType Leaf)) {
        throw 'É preciso configurar primeiro o perfil WireSock do GoLiveBypass. Consulte os pré-requisitos da release.'
    }
    [void](Get-UpdatedConfig ([IO.File]::ReadAllText($profileFile)) @(Get-ClientPaths $install))
    if ((Read-Host 'Instalar o plugin e os atalhos? [S/N]') -ne 'S') { return }
    [void][IO.Directory]::CreateDirectory($install.Plugins)
    $plugin = Join-Path $install.Plugins 'golivebypass.js'
    if (Test-Path -LiteralPath $plugin) {
        $backup = Join-Path $homeDir ('golivebypass-' + [guid]::NewGuid().ToString('N') + '.bak')
        Copy-Item -LiteralPath $plugin -Destination $backup
    }
    Copy-Item -LiteralPath "$PSScriptRoot\golivebypass.js" -Destination $plugin -Force
    [IO.File]::WriteAllText($location,$install.Root,$encoding)
    Install-Links $install
    Write-Host 'Instalado. Encerre o Discord pela bandeja e abra GoLive Phoenix na área de trabalho.' -ForegroundColor Green
    Write-Host 'A cada nova abertura o PowerShell pede autorização para reiniciar o WireSock.'
}
if ($MyInvocation.InvocationName -ne '.') { Invoke-Setup }