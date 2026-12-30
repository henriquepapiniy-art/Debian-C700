#!/bin/bash
set -euo pipefail
USER_NAME="c700admin"
KEY_TMP="$(mktemp)"
trap 'rm -f "$KEY_TMP"' EXIT
has_network() { ip route show default 2>/dev/null | grep -q .; }
clear || true
echo "Debian C700 — configuração inicial"
echo "Usuário: $USER_NAME"
echo "1/3 — Configurar rede"
nmcli networking on || true
while ! has_network; do
    echo
    echo "Nenhuma conexão detectada. Interfaces disponíveis:"
    nmcli device status || true
    echo "Abra o configurador para selecionar o Wi-Fi e informar a senha."
    if command -v nmtui >/dev/null 2>&1; then nmtui; else read -r -p "Conecte Ethernet e pressione Enter..." _; fi
done
echo
echo "Rede conectada:"; hostname -I || true
echo
echo "2/3 — Definir senha da conta Linux"
passwd "$USER_NAME"
echo
echo "3/3 — Cadastrar chave pública SSH"
echo "Cole a chave pública; a chave privada fica no seu telefone/cliente."
while true; do
    printf "Chave pública: "
    IFS= read -r SSH_KEY
    printf '%s\n' "$SSH_KEY" > "$KEY_TMP"
    if ssh-keygen -l -f "$KEY_TMP" >/dev/null 2>&1; then break; fi
    echo "Chave inválida. Tente novamente."
done
install -d -m 0700 -o "$USER_NAME" -g "$USER_NAME" "/home/$USER_NAME/.ssh"
install -m 0600 -o "$USER_NAME" -g "$USER_NAME" "$KEY_TMP" "/home/$USER_NAME/.ssh/authorized_keys"
systemctl enable ssh.service
systemctl restart ssh.service
echo
echo "Painel web: https://IP_DO_NOTEBOOK:8443"
echo "Senha inicial do painel (será exibida somente nesta configuração):"
PANEL_PASS="$(openssl rand -hex 12)"
install -d -m 0700 -o "$USER_NAME" -g "$USER_NAME" /var/lib/debian-c700
PANEL_HASH="$(python3 -c 'from werkzeug.security import generate_password_hash; import sys; print(generate_password_hash(sys.argv[1]))' "$PANEL_PASS")"
printf '{"password_hash":"%s","must_change":true}\n' "$PANEL_HASH" > /var/lib/debian-c700/panel.json
chown "$USER_NAME:$USER_NAME" /var/lib/debian-c700/panel.json
chmod 0600 /var/lib/debian-c700/panel.json
echo "$PANEL_PASS"
echo "Anote-a agora. No primeiro acesso será obrigatório criar outra senha."
systemctl enable --now debian-c700-panel.service nginx.service
systemctl disable c700-firstboot.service
rm -f /etc/systemd/system/c700-firstboot.service
systemctl daemon-reload
echo
echo "Concluído. SSH usa somente chave pública."
echo "IP(s):"; hostname -I || true
echo "Acesse https://IP_DO_NOTEBOOK:8443 na mesma rede."
echo "O navegador avisará sobre o certificado local autoassinado."
echo "Reinicie o notebook quando estiver pronto."
