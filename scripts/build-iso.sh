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
BASE_ISO="$WORK_DIR/$ISO_NAME"
SUMS="$WORK_DIR/SHA512SUMS"
TREE="$WORK_DIR/iso-tree"
OUTPUT="$OUT_DIR/debian-c700-amd64.iso"

if [[ ! -s "$BASE_ISO" ]]; then
  echo "Downloading $ISO_URL"
  wget --https-only --timeout=30 --tries=3 -O "$BASE_ISO" "$ISO_URL"
fi
wget --https-only --timeout=30 --tries=3 -q -O "$SUMS" "$ISO_DIR/SHA512SUMS"
EXPECTED="$(awk -v f="$ISO_NAME" '$2 == f || $2 == "*" f {print $1}' "$SUMS")"
if [[ -z "$EXPECTED" ]]; then
  echo "No SHA512 checksum found for $ISO_NAME" >&2
  exit 1
fi
printf '%s  %s\n' "$EXPECTED" "$BASE_ISO" | sha512sum --check -

rm -rf "$TREE"
mkdir -p "$TREE"
xorriso -osirrox on -indev "$BASE_ISO" -extract / "$TREE"
chmod -R u+rwX "$TREE"

install -m 0644 "$ROOT_DIR/preseed.cfg" "$TREE/preseed.cfg"
mkdir -p "$TREE/firstboot"
install -m 0750 "$ROOT_DIR/firstboot/c700-firstboot.sh" "$TREE/firstboot/c700-firstboot.sh"
install -m 0644 "$ROOT_DIR/firstboot/c700-firstboot.service" "$TREE/firstboot/c700-firstboot.service"

# Add unattended preseed arguments to BIOS ISOLINUX and UEFI GRUB entries.
python3 - "$TREE" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
args = " auto=true priority=critical preseed/file=/cdrom/preseed.cfg"
candidates = [
    root / "isolinux" / "txt.cfg",
    root / "boot" / "grub" / "grub.cfg",
]
changed = 0
for path in candidates:
    if not path.is_file():
        continue
    lines = path.read_text(errors="replace").splitlines()
    output = []
    for line in lines:
        stripped = line.lstrip()
        if stripped.startswith(("append ", "linux ", "linuxefi ")) and "preseed/file=" not in line:
            line += args
            changed += 1
        output.append(line)
    path.write_text("\n".join(output) + "\n")
if changed == 0:
    raise SystemExit("No installer kernel command lines were updated; refusing to emit an unattended ISO.")
print(f"Updated {changed} installer boot entries.")
PY

rm -f "$OUTPUT"
xorriso -indev "$BASE_ISO" -outdev "$OUTPUT" \
  -boot_image any replay \
  -map "$TREE/preseed.cfg" /preseed.cfg \
  -map "$TREE/firstboot" /firstboot \
  -map "$TREE/isolinux/txt.cfg" /isolinux/txt.cfg \
  -map "$TREE/boot/grub/grub.cfg" /boot/grub/grub.cfg \
  -commit -end

test -s "$OUTPUT"
REPORT="$WORK_DIR/el-torito-report.txt"
xorriso -indev "$OUTPUT" -report_el_torito plain > "$REPORT" 2>&1
grep -q "El Torito" "$REPORT"

# Read files back from the generated ISO and compare them with the source.
VERIFY_DIR="$WORK_DIR/verify"
rm -rf "$VERIFY_DIR"
mkdir -p "$VERIFY_DIR"
xorriso -osirrox on -indev "$OUTPUT" \
  -extract /preseed.cfg "$VERIFY_DIR/preseed.cfg" \
  -extract /firstboot/c700-firstboot.sh "$VERIFY_DIR/c700-firstboot.sh" \
  -extract /firstboot/c700-firstboot.service "$VERIFY_DIR/c700-firstboot.service"
cmp "$ROOT_DIR/preseed.cfg" "$VERIFY_DIR/preseed.cfg"
cmp "$ROOT_DIR/firstboot/c700-firstboot.sh" "$VERIFY_DIR/c700-firstboot.sh"
cmp "$ROOT_DIR/firstboot/c700-firstboot.service" "$VERIFY_DIR/c700-firstboot.service"
grep -q "tasksel/first multiselect" "$VERIFY_DIR/preseed.cfg"
grep -q "nmtui" "$VERIFY_DIR/c700-firstboot.sh"
grep -q "preseed/file=/cdrom/preseed.cfg" "$TREE/isolinux/txt.cfg"

sha256sum "$OUTPUT" | tee "$OUTPUT.sha256"
echo "ISO created; El Torito boot catalog and embedded installer files verified: $OUTPUT"
