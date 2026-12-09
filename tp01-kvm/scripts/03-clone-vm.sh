#!/usr/bin/env bash
# TP1 KVM/QEMU/libvirt - parcours Rocky Linux 9
# (pour Ubuntu : PREFIX=ubuntu OSVAR=ubuntu24.04 ./script.sh)
set -euo pipefail

export PREFIX="${PREFIX:-rocky9}"
export OSVAR="${OSVAR:-rocky9}"
export ISO="${ISO:-/var/lib/libvirt/boot/${PREFIX}.iso}"
export VM="${PREFIX}-vm01"
export CLONE="${PREFIX}-vm02"
export RESTORE="${PREFIX}-restore01"
export IMGDIR=/var/lib/libvirt/images
export DISK="$IMGDIR/$VM.qcow2"
export CAPTURE="$IMGDIR/${PREFIX}-os-capture-v1.qcow2"
export TEMPLATE="$IMGDIR/${PREFIX}-template-v1.qcow2"
export PROOF="$HOME/tp1-kvm/preuves"
V="virsh -c qemu:///system"

# Attend l'arrêt effectif de la VM $1 (virsh shutdown ne bloque pas)
wait_off() {
  for _ in $(seq 1 60); do
    case "$(sudo $V domstate "$1")" in
      "shut off"|"fermé") return 0 ;;
    esac
    sleep 3
  done
  echo "La VM $1 ne s'arrête pas" >&2
  return 1
}

# Exercice 6 : clone complet de la VM source
sudo $V shutdown "$VM" || true
wait_off "$VM"

[ -e "$IMGDIR/$CLONE.qcow2" ] && { echo "Le clone existe déjà." >&2; exit 1; }
sudo virt-clone \
  --connect qemu:///system \
  --original "$VM" \
  --name "$CLONE" \
  --file "$IMGDIR/$CLONE.qcow2"

for v in "$VM" "$CLONE"; do
  echo "--- $v ---"
  sudo $V domuuid "$v"
  sudo $V domiflist "$v"
  sudo $V domblklist "$v"
done
sudo qemu-img info "$IMGDIR/$CLONE.qcow2"   # aucun backing file attendu

cat <<'MSG'
Démarrer les VM puis, DANS CHAQUE VM, comparer :
  hostnamectl --static ; cat /etc/machine-id ; ip -br addr
  cat /opt/tp1/version.txt
  sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
MSG
