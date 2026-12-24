#!/usr/bin/env bash
# Déploie une VM KVM par dossier de output/ (ISO NoCloud "cidata" + virt-install --import)
# Usage : ./scripts/deploy.sh            (toutes les VM)
#         ./scripts/deploy.sh vm-web     (une seule)
set -euo pipefail

BASE="$(cd "$(dirname "$0")/.." && pwd)"
IMGDIR=/var/lib/libvirt/images
TEMPLATE="${TEMPLATE:-$IMGDIR/rocky9-template-v1.qcow2}"   # image généralisée du TP1
MEMORY="${MEMORY:-1024}"
VCPUS="${VCPUS:-1}"

[ -f "$TEMPLATE" ] || { echo "Template introuvable : $TEMPLATE" >&2; exit 1; }

if [ $# -gt 0 ]; then VMS=("$@"); else
  mapfile -t VMS < <(find "$BASE/output" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort)
fi

for NAME in "${VMS[@]}"; do
  SRC="$BASE/output/$NAME"
  [ -f "$SRC/user-data" ] || { echo "Lancer d'abord scripts/generate.py ($SRC vide)" >&2; exit 1; }
  DISK="$IMGDIR/$NAME.qcow2"
  SEED="$IMGDIR/seed-$NAME.iso"
  [ -e "$DISK" ] && { echo "$DISK existe déjà : ne pas réutiliser un disque déjà initialisé." >&2; exit 1; }

  # Disque indépendant (copie complète du template, qui reste intact)
  sudo qemu-img convert -p -f qcow2 -O qcow2 "$TEMPLATE" "$DISK"

  # ISO NoCloud : volume cidata, fichiers à la racine
  genisoimage -output "$SRC/seed.iso" -volid cidata -joliet -rock \
    "$SRC/user-data" "$SRC/meta-data" "$SRC/network-config"
  sudo cp "$SRC/seed.iso" "$SEED"
  sudo chown qemu:qemu "$SEED" "$DISK" 2>/dev/null || true
  sudo restorecon -v "$SEED" "$DISK" 2>/dev/null || true   # SELinux (Rocky)

  sudo virt-install --connect qemu:///system \
    --name "$NAME" \
    --memory "$MEMORY" --vcpus "$VCPUS" \
    --disk path="$DISK",format=qcow2,bus=virtio \
    --disk path="$SEED",device=cdrom \
    --network network=default,model=virtio \
    --import --os-variant generic \
    --graphics vnc,listen=127.0.0.1 \
    --noautoconsole
done

sudo virsh -c qemu:///system list --all
sudo virsh -c qemu:///system net-dhcp-leases default
