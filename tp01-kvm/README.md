# TP1 — Virtualisation avec KVM/QEMU et libvirt

**Étudiante :** Ilham Boudali
**Master :** Big Data et Cloud Computing (BD2C) — FSAC, année 2026/2027
**Module :** Virtualisation et Cloud Computing
**Parcours choisi :** Rocky Linux 9 (hôte et VM), architecture x86_64

> VM • Clones • Images d'OS • Templates

## Objectif

Créer une VM avec KVM/QEMU/libvirt, la cloner, capturer et réimporter une image
d'OS, construire un template généralisé, puis déployer deux instances (`app01`,
`app02`) aux identités distinctes avec cloud-init.

## Arborescence

```
tp1-kvm/
├── iso/                  # ISO d'installation (non versionnée)
│   └── rocky9.iso
├── images/               # disques des VM (non versionnés)
│   ├── rocky9-vm01.qcow2
│   └── rocky9-vm02.qcow2
├── templates/            # références généralisées (non versionnées)
│   └── rocky9-template-v1.qcow2
├── scripts/
│   ├── 01-install-kvm.sh         # Ex. 1-2 : diagnostic + installation des outils
│   ├── 02-create-vm.sh           # Ex. 3-5 : réseau, installation de la VM source
│   ├── 03-clone-vm.sh            # Ex. 6   : clone complet
│   ├── 04-create-template.sh     # Ex. 7-9 : capture, réimport, template
│   └── 05-deploy-instances.sh    # Ex. 10  : déploiement app01 / app02
├── preuves/              # sources XML, sommes de contrôle
├── docs/
│   ├── Compte-rendu_TP1_KVM.docx # compte rendu complet
│   └── captures/                 # captures d'écran, classées par partie
└── README.md
```

Les fichiers `.iso` et `.qcow2` pèsent plusieurs Go : ils restent sur la machine
et sont exclus par `.gitignore` (consigne du TP : ne pas déposer d'images).
Les dossiers sont conservés grâce à des fichiers `.gitkeep`.

## Reproduire le TP

```bash
cd scripts
./01-install-kvm.sh        # puis se déconnecter / reconnecter
# copier l'ISO Rocky 9 vérifiée vers /var/lib/libvirt/boot/rocky9.iso
./02-create-vm.sh          # installer la VM dans virt-manager (hostname srv-source)
```

Dans la VM source (`srv-source`), avant la suite :

```bash
sudo dnf install -y cloud-init qemu-guest-agent openssh-server
sudo systemctl enable --now sshd
sudo mkdir -p /opt/tp1
echo "Version applicative TP1 : v1" | sudo tee /opt/tp1/version.txt
```

```bash
./03-clone-vm.sh           # clone rocky9-vm02, comparer les identités
```

Préparation du template, dans la VM source :

```bash
sudo mkdir -p /etc/cloud/cloud.cfg.d
cat <<'CFG' | sudo tee /etc/cloud/cloud.cfg.d/99-z-tp.cfg
datasource_list: [ NoCloud, None ]
preserve_hostname: false
ssh_deletekeys: true
ssh_genkeytypes: [rsa, ecdsa, ed25519]
CFG
sudo cloud-init clean --logs --seed
sudo poweroff
```

```bash
./04-create-template.sh    # capture, réimport, template + virt-sysprep
./05-deploy-instances.sh   # app01 et app02
```

## Captures d'écran

Toutes les captures sont dans [`docs/captures/`](docs/captures/), nommées
`<Partie><Exercice>-<n°>-<contenu>.png`.

| Partie | Contenu | Captures |
|---|---|---|
| A | Diagnostic KVM, installation de libvirt, variables | `A1-*`, `A2-*` |
| B | Création et administration de la VM | `B4-*`, `B5-*` |
| C | Clone complet et comparaison des identités | `C6-*` |
| D | Capture de l'OS et réimportation | `D7-*`, `D8-*` |
| E | Template généralisé (cloud-init, virt-sysprep) | `E9-*` |
| F | Déploiement de `app01` / `app02` | `F10-*` |
| G | Formats RAW / QCOW2 | `G11-*` |

## Compte rendu

Réponses aux questions et analyses : [`docs/Compte-rendu_TP1_KVM.docx`](docs/Compte-rendu_TP1_KVM.docx).

## Sécurité

- Aucune clé privée, aucun secret ni image disque dans ce dépôt.
- La clé SSH du TP (`~/.ssh/tp1_kvm`) reste sur la machine hôte.
