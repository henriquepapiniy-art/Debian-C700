# Debian C700 — requisitos consolidados

Este documento é a referência única dos requisitos do projeto. Os itens abaixo descrevem o comportamento desejado; a presença neste documento, por si só, não significa que estejam implementados ou testados na ISO.

## Plataforma e hardware
- Base Debian 13 (Trixie).
- Arquitetura exclusiva x86_64 / AMD64 (64 bits).
- Alvo: notebook Compaq C700, Intel Celeron, 2 GB de RAM.
- Instalação no HD interno.
- Inicialização de instalação compatível com BIOS Legacy.
- Sistema instalado mínimo, sem GNOME, KDE, XFCE ou outro desktop completo.

## Mídia e instalação
- ISO personalizada com instalador iniciado automaticamente pelo boot.
- Interface de instalação gráfica e simples, quando tecnicamente viável no hardware.
- Antes de prosseguir, apresentar as interfaces de rede detectadas e aguardar a configuração da conectividade.
- Permitir selecionar uma rede Wi-Fi e informar sua senha; Ethernet também deve funcionar.
- Particionamento automático do HD interno, incluindo swap.
- Nunca selecionar o pendrive de instalação como destino. Interromper a instalação se a identificação do disco interno for ambígua.
- Exibir claramente que a instalação no HD é destrutiva e exige confirmação antes de apagar dados.

## Conta, painel e acesso remoto
- Criar a conta administrativa local `c700admin`.
- A senha inicial deve ser gerada aleatoriamente durante a instalação/primeira inicialização, exibida localmente uma única vez e substituída obrigatoriamente no primeiro acesso ao painel. Não gravar senhas fixas no repositório, na ISO ou nos logs.
- Disponibilizar painel web local responsivo, acessível pelo navegador de um celular na mesma rede.
- O painel deve funcionar independentemente do SSH.
- Começar com autenticação e informações básicas do sistema; não oferecer execução arbitrária de comandos no navegador.
- Configurar OpenSSH separadamente, sem login root e preferencialmente com autenticação por chave pública.
- Iniciar automaticamente os serviços necessários.

## Compilação e validação
- Construir a ISO por GitHub Actions.
- Gerar checksum SHA-256.
- Validar arquitetura, catálogo de boot, arquivos injetados e integridade da imagem.
- Testar inicialização e, quando possível, instalação em máquina virtual; o teste físico no Compaq C700 continua necessário.
- A cada alteração, preservar os requisitos e funcionalidades anteriores, corrigir falhas encontradas e gerar uma nova ISO acumulada.

## Estado de implementação
A implementação atual adiciona o frontend gráfico do Debian Installer (`installgui`), seleção de interface de rede pelo instalador, confirmação interativa do particionamento, proteção para excluir discos removíveis/USB, firstboot para senha Linux e chave SSH, painel HTTPS local com autenticação, senha aleatória de uso inicial e troca obrigatória, além de verificações no workflow. O painel usa certificado autoassinado e oferece apenas informações básicas de leitura. A compilação do artefato acumulado mais recente ainda está na fila do GitHub Actions; a validação de build não substitui teste em VM nem teste físico no Compaq C700. A interface é a interface gráfica do Debian Installer, não um instalador gráfico proprietário feito do zero.
