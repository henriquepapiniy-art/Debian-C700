#!/bin/bash
set -euo pipefail

USER_NAME="c700admin"
KEY_TMP="$(mktemp)"
trap 'rm -f "$KEY_TMP"' EXIT

clear || true
echo "Debian C700 — configuração inicial"
echo "Usuário local: $USER_NAME"
echo
echo "Defina uma senha local para a conta administrativa."
passwd "$USER_NAME"

echo
echo "Cole a chave pública SSH do seu telefone/cliente (linha ssh-ed25519 ou ssh-rsa)."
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
echo "Reinicie o notebook quando estiver pronto."
