#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/.work}"
OUT_DIR="${OUT_DIR:-$ROOT_DIR/dist}"
DEBIAN_VERSION="${DEBIAN_VERSION:-13.8.0}"
ISO_NAME="debian-${DEBIAN_VERSION}-amd64-netinst.iso"
ISO_URL="https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/$ISO_NAME"

mkdir -p "$WORK_DIR" "$OUT_DIR"
BASE_ISO="$WORK_DIR/$ISO_NAME"
TREE="$WORK_DIR/iso-tree"
OUTPUT="$OUT_DIR/debian-c700-amd64.iso"

if [[ ! -s "$BASE_ISO" ]]; then
  echo "Downloading $ISO_URL"
  wget --https-only --timeout=30 --tries=3 -O "$BASE_ISO" "$ISO_URL"
fi

rm -rf "$TREE"
mkdir -p "$TREE"
xorriso -osirrox on -indev "$BASE_ISO" -extract / "$TREE"

install -m 0644 "$ROOT_DIR/preseed.cfg" "$TREE/preseed.cfg"
mkdir -p "$TREE/firstboot"
install -m 0750 "$ROOT_DIR/firstboot/c700-firstboot.sh" "$TREE/firstboot/c700-firstboot.sh"
install -m 0644 "$ROOT_DIR/firstboot/c700-firstboot.service" "$TREE/firstboot/c700-firstboot.service"

# Add preseed boot arguments to BIOS and UEFI installer entries.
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
    if not path.exists():
        continue
    lines = path.read_text(errors="replace").splitlines()
    output = []
    for line in lines:
        stripped = line.lstrip()
        if stripped.startswith(("append ", "linux ", "linuxefi ")):
            if "preseed/file=" not in line:
                line += args
                changed += 1
        output.append(line)
    path.write_text("\n".join(output) + "\n")
if changed == 0:
    raise SystemExit("Could not find Debian installer kernel command lines; refusing to emit a non-automated ISO.")
print(f"Updated {changed} boot entries.")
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
sha256sum "$OUTPUT" | tee "$OUTPUT.sha256"
echo "ISO created: $OUTPUT"
