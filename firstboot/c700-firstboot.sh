#!/bin/bash
set -euo pipefail

USER_NAME="c700admin"
KEY_TMP="$(mktemp)"
trap 'rm -f "$KEY_TMP"' EXIT

has_network() {
    ip route show default 2>/dev/null | grep -q .
}

clear || true
echo "Debian C700 — configuração inicial"
echo "Usuário local: $USER_NAME"
echo
echo "1/3 — Configurar rede"
echo "O SSH só será ativado depois que a rede estiver conectada."
nmcli networking on || true

while ! has_network; do
    echo
    echo "Nenhuma rota de rede foi detectada."
    if command -v nmtui >/dev/null 2>&1; then
        echo "Selecione sua rede Wi-Fi e informe a senha no configurador."
        read -r -p "Pressione Enter para abrir o configurador..." _
        nmtui
    else
        echo "nmtui não está disponível. Conecte Ethernet ou configure a rede manualmente."
        read -r -p "Depois de conectar, pressione Enter para verificar novamente..." _
    fi
done

echo
echo "Rede conectada. Endereços:"
hostname -I || true
echo
echo "2/3 — Definir senha local"
passwd "$USER_NAME"

echo
echo "3/3 — Cadastrar chave pública SSH"
echo "Cole a chave pública do telefone/cliente (ssh-ed25519 ou ssh-rsa)."
echo "A chave privada deve permanecer no dispositivo cliente."
while true; do
    printf "Chave pública: "
    IFS= read -r SSH_KEY
    printf '%s\n' "$SSH_KEY" > "$KEY_TMP"
    if ssh-keygen -l -f "$KEY_TMP" >/dev/null 2>&1; then
        break
    fi
    echo "Formato de chave inválido. Tente novamente."
done

install -d -m 0700 -o "$USER_NAME" -g "$USER_NAME" "/home/$USER_NAME/.ssh"
install -m 0600 -o "$USER_NAME" -g "$USER_NAME" "$KEY_TMP" "/home/$USER_NAME/.ssh/authorized_keys"

systemctl enable ssh.service
systemctl restart ssh.service
systemctl disable c700-firstboot.service
rm -f /etc/systemd/system/c700-firstboot.service
systemctl daemon-reload

echo
echo "Configuração concluída. SSH habilitado somente por chave pública."
echo "Endereço IP:"
hostname -I || true
echo
echo "Acesse pelo cliente SSH usando o usuário $USER_NAME."
echo "Reinicie o notebook quando estiver pronto."
