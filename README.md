# Debian C700 — servidor remoto para Compaq C700

ISO personalizada baseada no Debian 13, exclusivamente AMD64/x86_64 (64 bits), destinada ao Compaq C700 com recursos modestos.

## Recursos incluídos

- Debian Installer com frontend gráfico (`installgui`) e perfil automatizado.
- Português do Brasil, teclado brasileiro e fuso America/Sao_Paulo.
- Configuração de rede na etapa do instalador; Ethernet DHCP e Wi-Fi quando placa e firmware forem reconhecidos.
- Sistema instalado sem GNOME, KDE, XFCE ou sessão gráfica permanente.
- Particionamento automático do único disco interno fixo detectado, com swap.
- Exclusão de discos removíveis e USB; se não houver exatamente um disco interno elegível, o instalador aborta.
- Conta `c700admin`, senha Linux definida no primeiro boot.
- SSH sem login root e sem senha via SSH; cadastro de chave pública no primeiro boot.
- Painel HTTPS local independente do SSH na porta 8443, com senha inicial aleatória e troca obrigatória no primeiro acesso.
- Serviços do painel e Nginx iniciados automaticamente.

## Instalação

1. Faça backup: o particionamento apaga os dados do HD interno selecionado.
2. Desconecte outros discos externos e inicialize a ISO.
3. Configure Ethernet ou Wi-Fi na etapa de rede do instalador gráfico.
4. Confira cuidadosamente o HD interno na etapa de particionamento e confirme a operação destrutiva.
5. No primeiro boot, defina a senha Linux, cadastre uma chave pública SSH e anote a senha aleatória do painel, exibida uma única vez.
6. Na mesma rede, acesse `https://IP_DO_NOTEBOOK:8443`. O certificado é autoassinado e o navegador exibirá um aviso. Troque a senha no primeiro acesso.

## Segurança e limitações

- Não coloque senhas, chaves privadas ou tokens no repositório ou na ISO.
- O painel não oferece terminal remoto nem execução arbitrária de comandos.
- HTTPS usa certificado autoassinado gerado durante a instalação; o navegador não confiará automaticamente nele.
- SSH só é habilitado após cadastro de chave pública.
- A senha inicial do painel é gerada localmente, não entra no repositório nem nos logs do build.
- A proteção de disco usa removibilidade e caminho sysfs para excluir USB; confira o destino antes de confirmar.

## Construção e validação

O workflow **Build Debian C700 ISO** baixa a ISO netinst oficial AMD64, valida SHA-512, injeta preseed, firstboot e painel, remasteriza com xorriso e verifica o catálogo El Torito, os argumentos de boot e os arquivos extraídos. Também executa verificações sintáticas de Bash e Python.

Para construir manualmente em Debian/Ubuntu, instale `xorriso`, `wget`, `python3` e `coreutils`, então execute:

    scripts/build-iso.sh

O artefato `debian-c700-amd64` é publicado pelo GitHub Actions. O build não substitui teste de instalação em VM e no Compaq C700; Wi-Fi depende do chipset e firmware disponíveis.
