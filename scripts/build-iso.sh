#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/.work}"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/dist}"
DEBIAN_VERSION="${DEBIAN_VERSION:-13.8.0}"
ISO_NAME="debian-${DEBIAN_VERSION}-amd64-netinst.iso"
ISO_DIR="https://cdimage.debian.org/debian-cd/current/amd64/iso-cd"
ISO_URL="$ISO_DIR/$ISO_NAME"
mkdir -p "$WORK_DIR" "$OUT_DIR"
BASE_ISO="$WORK_DIR/$ISO_NAME"; SUMS="$WORK_DIR/SHA512SUMS"; TREE="$WORK_DIR/iso-tree"
OUTPUT="$OUT_DIR/debian-c700-amd64.iso"
if [[ ! -s "$BASE_ISO" ]]; then wget --https-only --timeout=30 --tries=3 -O "$BASE_ISO" "$ISO_URL"; fi
wget --https-only --timeout=30 --tries=3 -q -O "$SUMS" "$ISO_DIR/SHA512SUMS"
EXPECTED="$(awk -v f="$ISO_NAME" '$2 == f || $2 == "*" f {print $1}' "$SUMS")"
[[ -n "$EXPECTED" ]] || { echo "Missing SHA512 for $ISO_NAME" >&2; exit 1; }
printf '%s  %s\n' "$EXPECTED" "$BASE_ISO" | sha512sum --check -
rm -rf "$TREE"; mkdir -p "$TREE"
xorriso -osirrox on -indev "$BASE_ISO" -extract / "$TREE"
chmod -R u+rwX "$TREE"
install -m 0644 "$ROOT_DIR/preseed.cfg" "$TREE/preseed.cfg"
mkdir -p "$TREE/firstboot" "$TREE/panel"
install -m 0750 "$ROOT_DIR/firstboot/c700-firstboot.sh" "$TREE/firstboot/c700-firstboot.sh"
install -m 0644 "$ROOT_DIR/firstboot/c700-firstboot.service" "$TREE/firstboot/c700-firstboot.service"
install -m 0644 "$ROOT_DIR/panel/app.py" "$TREE/panel/app.py"
install -m 0644 "$ROOT_DIR/panel/debian-c700-panel.service" "$TREE/panel/debian-c700-panel.service"
install -m 0644 "$ROOT_DIR/panel/nginx-debian-c700.conf" "$TREE/panel/nginx-debian-c700.conf"
python3 - "$TREE" <<'PY'
from pathlib import Path
import sys
root=Path(sys.argv[1])
args=" installgui auto=true priority=critical preseed/file=/cdrom/preseed.cfg"
paths=[root/"isolinux"/"txt.cfg",root/"boot"/"grub"/"grub.cfg"]
changed=0
for p in paths:
    if not p.is_file(): continue
    out=[]
    for line in p.read_text(errors="replace").splitlines():
        s=line.lstrip()
        if s.startswith(("append ","linux ","linuxefi ")) and "preseed/file=" not in line:
            line += args; changed += 1
        out.append(line)
    p.write_text("\n".join(out)+"\n")
if changed == 0: raise SystemExit("No BIOS/UEFI installer boot entries updated.")
print(f"Updated {changed} graphical installer boot entries.")
PY
rm -f "$OUTPUT"
xorriso -indev "$BASE_ISO" -outdev "$OUTPUT" -boot_image any replay \
  -map "$TREE/preseed.cfg" /preseed.cfg \
  -map "$TREE/firstboot" /firstboot \
  -map "$TREE/panel" /panel \
  -map "$TREE/isolinux/txt.cfg" /isolinux/txt.cfg \
  -map "$TREE/boot/grub/grub.cfg" /boot/grub/grub.cfg \
  -commit -end
test -s "$OUTPUT"
REPORT="$WORK_DIR/el-torito-report.txt"
xorriso -indev "$OUTPUT" -report_el_torito plain > "$REPORT" 2>&1
grep -q "El Torito" "$REPORT"
VERIFY="$WORK_DIR/verify"; rm -rf "$VERIFY"; mkdir -p "$VERIFY"
xorriso -osirrox on -indev "$OUTPUT" \
  -extract /preseed.cfg "$VERIFY/preseed.cfg" \
  -extract /firstboot/c700-firstboot.sh "$VERIFY/c700-firstboot.sh" \
  -extract /panel/app.py "$VERIFY/app.py" \
  -extract /panel/debian-c700-panel.service "$VERIFY/panel.service" \
  -extract /panel/nginx-debian-c700.conf "$VERIFY/nginx.conf"
cmp "$ROOT_DIR/preseed.cfg" "$VERIFY/preseed.cfg"
cmp "$ROOT_DIR/firstboot/c700-firstboot.sh" "$VERIFY/c700-firstboot.sh"
cmp "$ROOT_DIR/panel/app.py" "$VERIFY/app.py"
cmp "$ROOT_DIR/panel/debian-c700-panel.service" "$VERIFY/panel.service"
cmp "$ROOT_DIR/panel/nginx-debian-c700.conf" "$VERIFY/nginx.conf"
grep -q "installgui" "$TREE/isolinux/txt.cfg"
grep -q "python3-flask" "$VERIFY/preseed.cfg"
grep -q "must_change" "$VERIFY/app.py"
sha256sum "$OUTPUT" | tee "$OUTPUT.sha256"
echo "ISO built; El Torito, GUI boot argument, preseed and panel payload verified: $OUTPUT"
