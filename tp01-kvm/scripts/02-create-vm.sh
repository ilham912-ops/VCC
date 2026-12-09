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

# Exercices 3, 4 et 5 : réseau NAT, installation de la VM source
[ -f "$ISO" ] || { echo "ISO absente : $ISO (la copier d'abord, après vérification du checksum)" >&2; exit 1; }
[ -e "$DISK" ] && { echo "Le disque $DISK existe déjà, choisir un autre nom." >&2; exit 1; }

sudo $V net-list --all
sudo $V net-start default 2>/dev/null || true
sudo $V net-autostart default

virt-install --osinfo list | grep -Ei 'ubuntu|rocky' || true

sudo virt-install \
  --connect qemu:///system \
  --name "$VM" \
  --memory 2048 \
  --vcpus 2 \
  --disk path="$DISK",size=15,format=qcow2,bus=virtio \
  --cdrom "$ISO" \
  --network network=default,model=virtio \
  --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
  --os-variant "$OSVAR" \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole

cat <<MSG
Terminer l'installation dans virt-manager (nom d'hôte : srv-source, DHCP, SSH).
Puis relever la configuration :
  sudo $V dominfo $VM
  sudo $V domblklist $VM
  sudo $V domiflist $VM
  sudo $V dumpxml $VM > $PROOF/source.xml
MSG
