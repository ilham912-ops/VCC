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

# Exercices 1 et 2 : vérification de la virtualisation + installation des outils
echo "== Exercice 1 : diagnostic =="
lscpu
grep -Eoc '(vmx|svm)' /proc/cpuinfo || true
lsmod | grep kvm || true
test -e /dev/kvm && ls -l /dev/kvm
df -h /var/lib/libvirt 2>/dev/null || df -h /var

echo "== Exercice 2 : installation =="
. /etc/os-release
if [[ "$ID" == "ubuntu" ]]; then
  sudo apt update
  sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients \
    virtinst virt-manager virt-viewer qemu-utils libguestfs-tools genisoimage
  sudo usermod -aG libvirt,kvm "$USER"
else
  sudo dnf install -y qemu-kvm libvirt virt-install virt-manager \
    virt-viewer qemu-img libguestfs-tools genisoimage
  sudo usermod -aG libvirt "$USER"
fi
sudo systemctl enable --now libvirtd

sudo virsh -c qemu:///system list --all
for c in virt-install virt-clone qemu-img virt-sysprep genisoimage; do
  command -v "$c" || { echo "Outil manquant : $c" >&2; exit 1; }
done

mkdir -p "$PROOF"
sudo mkdir -p "$IMGDIR" /var/lib/libvirt/boot
echo "OK - se déconnecter/reconnecter pour actualiser les groupes."
