$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\Phoenix.ps1"
function Assert-True($result,$label) {
    if (!$result) { throw "Falha: $label" }
    Write-Output "OK $label"
}
foreach ($file in 'Build.ps1','Install.ps1','Start.ps1','Phoenix.ps1') {
    $body=[IO.File]::ReadAllText((Join-Path $PSScriptRoot $file))
    [void][scriptblock]::Create($body)
}
$base = Join-Path (Get-Item -LiteralPath $env:TEMP).FullName ('GoLiveTests-'+[guid]::NewGuid().ToString('N'))
$root = Join-Path $base 'Pasta com espaço'
$legacy = Join-Path $base 'DiscordPhoenix'
$folders = @("$root\phoenix-2.0.9","$root\phoenix-2.0.10","$root\app-1.0.9000","$legacy\app")
$files=@()
try {
    foreach ($dir in $folders) {
        [void][IO.Directory]::CreateDirectory($dir)
        $files += Join-Path $dir 'Discord.exe'
    }
    $files += Join-Path $root 'Update.exe'
    $files += Join-Path $root 'phoenix-2.0.10\discord_media.exe'
    foreach ($file in $files) { [IO.File]::WriteAllText($file,'') }
    $detected=Resolve-Phoenix $root
    Assert-True ($detected.App -eq $folders[1]) '2.0.10 > 2.0.9'
    Assert-True ((Resolve-Phoenix $folders[0]).App -eq $folders[1]) 'subpasta antiga -> nova'
    Assert-True ((Resolve-Phoenix ('"'+$root+'"')).Root -eq $root) 'caminho manual com aspas'
    Assert-True ((Resolve-Phoenix $folders[3]).Plugins -eq "$legacy\sunbird\plugins") 'layout antigo'
    Assert-True (!(Resolve-Phoenix $folders[2])) 'recusa Discord convencional'
    Assert-True (!(Resolve-Phoenix "$root\inexistente")) 'recusa pasta inexistente'
    $apps=@(Get-ClientPaths $detected)
    $cfg=Get-UpdatedConfig '#@ws:AllowedApps = exemplo' $apps
    Assert-True ($apps.Count -eq 2 -and $cfg.Contains('exemplo') -and $cfg.Contains('discord_media.exe')) 'filtro preserva aplicativos'
    Assert-True ((Get-UpdatedConfig $cfg $apps) -ceq $cfg) 'sem duplicação'
    $location=Join-Path $base 'discord-root.txt'
    $files += $location
    [IO.File]::WriteAllText($location,$root)
    Assert-True ((Find-Phoenix).Root -eq $root) 'prioridade da seleção salva'
} finally {
    foreach ($file in $files) { if ([IO.File]::Exists($file)) { [IO.File]::Delete($file) } }
    foreach ($dir in ($folders + @($root,$legacy,$base))) {
        if ([IO.Directory]::Exists($dir)) { [IO.Directory]::Delete($dir,$false) }
    }
}