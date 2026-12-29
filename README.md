# Debian C700 Remote Server

ISO instaladora personalizada do Debian 13 amd64 para transformar o Compaq C700 em um servidor leve, sem ambiente gráfico e administrado por SSH.

## Perfil do sistema

- Debian 13 (Trixie), amd64.
- Inicialização de instalação em BIOS Legacy/El Torito; UEFI também é mantido quando disponível na imagem-base.
- Sem GNOME, KDE, XFCE, servidor gráfico ou gerenciador de janelas.
- Instalação mínima, com seleção de tarefas de desktop desativada.
- Interface em português do Brasil, teclado brasileiro e fuso America/Sao_Paulo.
- NetworkManager, Ethernet DHCP e configuração Wi-Fi no primeiro boot.
- Firmware para famílias comuns Intel, Realtek, Atheros e Broadcom; o suporte exato depende do chipset WLAN do notebook.
- SSH habilitado somente depois do cadastro de uma chave pública.
- Conta administrativa c700admin, senha definida localmente no primeiro boot.
- Particionamento automático com receita atomic (inclui swap).
- Proteção contra seleção acidental de pendrive: exige exatamente um disco fixo interno detectado.

## Primeiro boot

1. Conecte Ethernet ou configure o Wi-Fi pelo nmtui.
2. Defina a senha local de c700admin.
3. Cole a chave pública SSH do telefone/cliente.
4. O SSH será habilitado com autenticação por chave; login root e senha via SSH ficam desativados.

Nunca coloque uma chave privada, senha ou token no repositório/ISO.

## Construção

O workflow Build Debian C700 ISO baixa a ISO netinst oficial, valida o SHA-512 da imagem-base, injeta o perfil e remasteriza a mídia mantendo os dados de boot.

Para gerar manualmente em Debian/Ubuntu, instale xorriso, wget, python3 e coreutils, então execute:

    scripts/build-iso.sh

O artefato debian-c700-amd64 é publicado no GitHub Actions.

## Instalação destrutiva — leia antes de iniciar

A instalação apaga as partições e os dados do único disco interno detectado. Faça backup e desconecte discos externos/unidades que não devam ser apagadas. A proteção interrompe o particionamento se detectar zero ou mais de um disco interno, mas a seleção ainda deve ser conferida antes de usar a ISO em hardware real.

## Validação e limitações

O workflow valida a integridade da ISO, os arquivos injetados e o catálogo El Torito. Isso não substitui um teste completo de instalação em máquina virtual nem um teste físico no Compaq C700. Firmware Wi-Fi pode variar conforme a placa instalada; Ethernet é o caminho mais confiável para a instalação inicial.
