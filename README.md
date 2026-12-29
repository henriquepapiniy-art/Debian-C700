# Debian C700 Remote Server

Projeto de ISO instaladora do Debian 13 amd64 para reaproveitar o Compaq C700 como servidor remoto leve.

## Perfil

- Debian 13 (Trixie), amd64, compatibilidade BIOS Legacy/MBR.
- Instalação mínima, sem ambiente gráfico.
- SSH, sudo, swap e DHCP.
- Usuário local temporário `c700admin`.
- No primeiro boot, o assistente local pede a senha do usuário e uma chave pública SSH. O SSH só é habilitado depois dessa configuração.
- O particionamento é automático e destrutivo no único disco interno detectado. Se houver mais de um disco candidato, a instalação deve parar sem particionar.

## Gerar a ISO

O workflow **Build Debian C700 ISO** gera a imagem e publica o artefato `debian-c700-amd64.iso` no GitHub Actions.

Também é possível executar `scripts/build-iso.sh` em Debian/Ubuntu com `xorriso`, `wget`, `sed` e `coreutils` instalados.

## Atenção: instalação destrutiva

A instalação apaga as partições e os dados do único disco interno detectado. Desconecte discos externos e unidades que não devam ser apagadas. Faça primeiro um teste em máquina virtual. A ISO ainda precisa ser validada em VM e no Compaq C700 antes de ser considerada pronta para uso.

## Rede

Ethernet com DHCP é o caminho recomendado durante a instalação. Se o notebook depender de Wi-Fi, a disponibilidade do firmware e do driver precisa ser verificada no hardware real; não há senha Wi-Fi embutida na ISO.

## Estado

Estrutura inicial do projeto. O artefato só será considerado pronto depois que o workflow terminar com sucesso e os testes de boot/instalação forem concluídos.