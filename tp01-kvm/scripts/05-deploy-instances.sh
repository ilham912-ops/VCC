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

# Exercice 10 : déployer app01 et app02 depuis le template (cloud-init NoCloud)
KEY="$HOME/.ssh/tp1_kvm"
[ -f "$KEY" ] || ssh-keygen -t ed25519 -f "$KEY" -C "tp1-kvm"
PUBKEY="$(cat "$KEY.pub")"

for N in app01 app02; do
  WORK="$HOME/tp1-kvm/seed-$N"
  INSTANCE_DISK="$IMGDIR/${PREFIX}-$N.qcow2"
  SEED="/var/lib/libvirt/boot/${PREFIX}-$N-seed.iso"
  [ -e "$INSTANCE_DISK" ] && { echo "$INSTANCE_DISK existe déjà." >&2; exit 1; }
  mkdir -p "$WORK"

  sudo qemu-img convert -p -f qcow2 -O qcow2 "$TEMPLATE" "$INSTANCE_DISK"
  sudo virt-sysprep --enable customize -a "$INSTANCE_DISK"

  cat > "$WORK/meta-data" <<META
instance-id: tp1-${PREFIX}-${N}-v1
local-hostname: $N
META

  cat > "$WORK/user-data" <<USER
#cloud-config
preserve_hostname: false
hostname: $N
manage_etc_hosts: true
ssh_deletekeys: true
ssh_genkeytypes: [rsa, ecdsa, ed25519]
ssh_pwauth: false
disable_root: true
users:
  - default
  - name: etudiant
    groups: [adm]
    sudo: ["ALL=(ALL) NOPASSWD:ALL"]
    shell: /bin/bash
    lock_passwd: true
    ssh_authorized_keys:
      - $PUBKEY
write_files:
  - path: /etc/tp-instance
    permissions: '0644'
    content: |
      Instance : $N
      Reference : ${PREFIX}-template-v1
USER

  genisoimage -output "$WORK/seed.iso" -volid cidata -joliet -rock \
    "$WORK/user-data" "$WORK/meta-data"
  sudo cp "$WORK/seed.iso" "$SEED"

  sudo virt-install \
    --connect qemu:///system \
    --name "${PREFIX}-$N" \
    --memory 2048 --vcpus 2 \
    --import \
    --disk path="$INSTANCE_DISK",format=qcow2,bus=virtio \
    --disk path="$SEED",device=cdrom,readonly=on \
    --network network=default,model=virtio \
    --channel unix,target_type=virtio,name=org.qemu.guest_agent.0 \
    --os-variant "$OSVAR" \
    --graphics vnc,listen=127.0.0.1 \
    --noautoconsole
done

sudo $V net-dhcp-leases default
echo "Connexion : ssh -i $KEY etudiant@<IP>"
echo "Contrôle du template : sha256sum -c $PROOF/template.sha256"
