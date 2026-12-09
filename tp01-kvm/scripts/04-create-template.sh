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

# Exercices 7, 8 et 9 (partie hôte) : capture, réimportation, template généralisé
# PRÉREQUIS (dans la VM source, voir README) : cloud-init installé, config NoCloud,
# 'cloud-init clean --logs --seed' puis 'poweroff'.
sudo $V domstate "$VM"
read -r -p "La VM $VM est-elle bien ARRÊTÉE ? [oui/N] " ok
[ "$ok" = "oui" ] || exit 1
mkdir -p "$PROOF"

echo "== Exercice 7 : capture =="
[ -e "$CAPTURE" ] && { echo "$CAPTURE existe déjà." >&2; exit 1; }
sudo qemu-img convert -p -f qcow2 -O qcow2 "$DISK" "$CAPTURE"
sudo qemu-img info "$CAPTURE"
sudo qemu-img check -f qcow2 "$CAPTURE"
sudo sha256sum "$CAPTURE" | tee "$PROOF/capture.sha256"
sudo $V dumpxml "$VM" > "$PROOF/capture-config.xml"

echo "== Exercice 8 : réimportation =="
sudo qemu-img convert -p -f qcow2 -O qcow2 "$CAPTURE" "$IMGDIR/$RESTORE.qcow2"
sudo virt-install \
  --connect qemu:///system \
  --name "$RESTORE" \
  --memory 2048 --vcpus 2 \
  --import \
  --disk path="$IMGDIR/$RESTORE.qcow2",format=qcow2,bus=virtio \
  --network network=default,model=virtio \
  --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
  --os-variant "$OSVAR" \
  --graphics vnc,listen=127.0.0.1 \
  --noautoconsole
echo "Vérifier dans $RESTORE : os-release, /opt/tp1/version.txt, machine-id. Puis l'arrêter."
read -r -p "Entrée quand $RESTORE est arrêtée... " _

echo "== Exercice 9 : template généralisé (sur une COPIE) =="
[ -e "$TEMPLATE" ] && { echo "$TEMPLATE existe déjà." >&2; exit 1; }
sudo qemu-img convert -p -f qcow2 -O qcow2 "$DISK" "$TEMPLATE"
sudo virt-sysprep --list-operations | head -n 5
sudo virt-sysprep -a "$TEMPLATE" \
  --operations machine-id,ssh-hostkeys,udev-persistent-net,logfiles,tmp-files,bash-history
sudo qemu-img check -f qcow2 "$TEMPLATE"
sudo qemu-img info "$TEMPLATE"
sudo sha256sum "$TEMPLATE" | tee "$PROOF/template.sha256"
