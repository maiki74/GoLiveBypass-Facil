# GoLive Phoenix para Windows x64

[Baixar GoLive-Phoenix-v1.0.0.cmd](https://github.com/maiki74/GoLiveBypass-Facil/releases/download/phoenix-v1.0.0/GoLive-Phoenix-v1.0.0.cmd)

O arquivo contém o instalador, o inicializador e o plugin JavaScript do Phoenix. Não instala Equicord nem altera o executável do Discord.

## Antes de instalar

- Tenha Discord Phoenix e [Sunbird](https://github.com/sunbird-tools/sunbird) instalados e abra o Sunbird ao menos uma vez.
- É necessário ter o serviço e o perfil WireSock já configurados pelo GoLiveBypass Fácil. Se ainda não usa o GoLive, veja a [configuração do GoLiveBypass Fácil](../README.md#instalar). Este CMD não cria uma VPN nem importa chaves.
- O serviço esperado é `wiresock-client-service` com o perfil `%LOCALAPPDATA%\GoLiveBypass\plugin-vpn\wiresock-discord.conf`. Outro perfil interrompe a instalação para preservar a configuração atual.

## Instalação

1. Abra o CMD sem executar como administrador.
2. Use **1** para aceitar a pasta detectada, **2** para procurar pelo seletor do Windows ou **3** para colar o caminho. Pode ser a pasta Discord que contém Update.exe e phoenix-2.x, a própria pasta phoenix-2.x ou DiscordPhoenix\app na instalação antiga.
3. Confira os caminhos e confirme com **S**. Se já existir um ícone compatível do Discord na barra, você pode reaproveitá-lo. A escolha é opcional.
4. Encerre o Discord pela bandeja e abra **GoLive Phoenix** no menu Iniciar ou na área de trabalho. Verifique o plugin golivebypass em Configurações → Sunbird → Plugins.

O inicializador redetecta a versão mais recente da pasta escolhida, acrescenta os caminhos de cliente e mídia ao filtro e pede elevação pelo PowerShell para reiniciar o WireSock. O reinício interrompe brevemente o túnel compartilhado. Se a autorização for cancelada, o inicializador não abre o Phoenix. Abrir diretamente o Sunbird ou restaurar uma janela minimizada não executa essa rotina.

Para mudar a pasta, execute o CMD novamente. O instalador guarda a seleção e os backups em `%LOCALAPPDATA%\GoLivePhoenix`. Se o atalho fixado foi trocado, a cópia original está em `Discord-original.lnk`. O comando /golive consulta o país de saída HTTPS na Cloudflare. Essa consulta não verifica o tráfego de uma transmissão.

## Verificação e compilação

Execute `GoLive-Phoenix-v1.0.0.cmd --check` para verificar a detecção sem alterar a VPN ou os atalhos. Na pasta phoenix-windows, use Windows PowerShell 5.1 para testar e gerar a release.

```powershell
.\Test.ps1
.\Build.ps1 -OutputDirectory "$env:TEMP\GoLiveBuild"
```

O CMD carrega os arquivos de texto incorporados. Não baixa scripts na execução. Licença GPL-3.0 conforme o repositório. Créditos ao GoLiveBypass de bezumiya.