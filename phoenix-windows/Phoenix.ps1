# Localização compartilhada pelo instalador e pelo inicializador.
$ErrorActionPreference = 'Stop'
$homeDir = Join-Path $env:LOCALAPPDATA 'GoLivePhoenix'
$location = Join-Path $homeDir 'discord-root.txt'
$sunbird = Join-Path $env:LOCALAPPDATA 'Sunbird\sunbird.exe'
$vpnDir = Join-Path $env:LOCALAPPDATA 'GoLiveBypass\plugin-vpn'
$profileFile = Join-Path $vpnDir 'wiresock-discord.conf'
$sdk = Join-Path $env:ProgramW6432 'WireSock Secure Connect\sdk\wiresock-client.exe'
$expectedImage = '"{0}" service -config "{1}" -log-level info -network-lock disabled' -f $sdk,$profileFile
$encoding = New-Object Text.UTF8Encoding($false)

function Resolve-Phoenix([string]$Folder) {
    if (!$Folder) { return }
    $Folder = $Folder.Trim().Trim('"')
    if ($Folder -match '[,;\r\n]' -or $Folder -notmatch '^[a-zA-Z]:\\') { return }
    $dir = Get-Item -LiteralPath $Folder -ErrorAction SilentlyContinue
    if (!$dir -or !$dir.PSIsContainer) { return }
    if ($dir.Name -match '^phoenix-\d+(\.\d+){1,3}$|^app$|^phoenix$' -and $dir.Parent) {
        if ($dir.Name -ne 'phoenix' -or (Test-Path -LiteralPath (Join-Path $dir.Parent.FullName 'Update.exe'))) { $dir = $dir.Parent }
    }
    $root = $dir.FullName
    $build = Get-ChildItem -LiteralPath $root -Directory -Filter 'phoenix-*' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^phoenix-\d+(\.\d+){1,3}$' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'Discord.exe') -PathType Leaf) } |
        Sort-Object { [version]$_.Name.Substring(8) } -Descending | Select-Object -First 1
    if ($build -and (Test-Path -LiteralPath (Join-Path $root 'Update.exe') -PathType Leaf)) {
        $app = $build.FullName
        $data = Join-Path $root 'phoenix'
    } elseif ((Test-Path -LiteralPath "$root\app\Discord.exe" -PathType Leaf) -and
        ((Test-Path -LiteralPath "$root\app\discord_media.exe") -or (Test-Path -LiteralPath "$root\app\DiscordDevelopment.exe") -or $dir.Name -eq 'DiscordPhoenix')) {
        $app = Join-Path $root 'app'
        $data = $root
    } else { return }
    [pscustomobject]@{Root=$root; App=$app; Plugins=(Join-Path $data 'sunbird\plugins')}
}
function Find-Phoenix {
    $candidates = @()
    foreach ($file in $location,(Join-Path $env:LOCALAPPDATA 'Sunbird\discord.txt')) {
        if (Test-Path -LiteralPath $file -PathType Leaf) { $candidates += [IO.File]::ReadAllText($file).Trim() }
    }
    foreach ($p in (Get-Process -Name Discord -ErrorAction SilentlyContinue)) {
        if ($p.Path -match '\\(phoenix-[0-9.]+|app)\\Discord.exe$') { $candidates += Split-Path $p.Path }
    }
    foreach ($name in 'Discord','DiscordPhoenix','DiscordPTB','DiscordCanary','DiscordDevelopment') {
        $candidates += Join-Path $env:LOCALAPPDATA $name
    }
    foreach ($candidate in $candidates) {
        $result = Resolve-Phoenix $candidate
        if ($result) { return $result }
    }
}
function Get-GoLiveService {
    $service = Get-CimInstance Win32_Service -Filter "Name='wiresock-client-service'"
    if ($service -and $service.PathName -ine $expectedImage) {
        throw 'O WireSock pertence a outro perfil. Nenhuma configuração desse serviço foi substituída.'
    }
    return $service
}
function Get-ClientPaths($install) {
    foreach ($name in 'Discord.exe','DiscordDevelopment.exe','discord_media.exe') {
        $file = Join-Path $install.App $name
        if (Test-Path -LiteralPath $file -PathType Leaf) { $file }
    }
}
function Get-UpdatedConfig([string]$content, [string[]]$apps) {
    $matchesFound = [regex]::Matches($content,'(?im)^[ \t]*#@ws:[ \t]*AllowedApps[ \t]*=[ \t]*([^\r\n]*)')
    if ($matchesFound.Count -ne 1 -or !$matchesFound[0].Groups[1].Value.Trim()) { throw 'Filtro AllowedApps ausente ou inválido.' }
    $row = $matchesFound[0]
    $existing = @($row.Groups[1].Value.Split(',') | ForEach-Object { $_.Trim() })
    $extra = @($apps | Where-Object { $existing -notcontains $_ })
    if (!$extra.Count) { return $content }
    return $content.Insert($row.Index+$row.Length,', '+($extra -join ', '))
}