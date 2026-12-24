# TP2 — Personnalisation et automatisation des VM avec Cloud-Init

**Étudiante :** Ilham Boudali
**Master :** Big Data et Cloud Computing (BD2C) — FSAC, 2026/2027
**Module :** Virtualisation et Cloud Computing
**Environnement :** Rocky Linux 9, KVM/libvirt, image généralisée `rocky9-template-v1.qcow2` du TP1

## Objectif

Injecter une configuration **NoCloud** (ISO `cidata`) dans des VM KVM : utilisateurs,
clé SSH, réseau, paquets. Puis industrialiser : un **inventaire YAML**, des **profils**
et des **templates Jinja2** génèrent la configuration de plusieurs VM (web, base de
données, administration).

## Arborescence

```
tp02-cloudinit/
├── images/                  # template qcow2 (non versionné)
├── cloud-init/              # exercices 2 à 7 : fichiers écrits à la main
│   ├── user-data.yaml
│   ├── meta-data.yaml
│   └── network-config.yaml
├── profiles/                # exercice 8 : un profil = des données, pas un cloud-config
│   ├── web.yaml
│   ├── database.yaml
│   └── admin.yaml
├── templates/               # exercice 9 : templates Jinja2
│   ├── user-data.j2
│   └── network-config.j2
├── inventaire/
│   └── vms.yaml             # exercice 10 : la liste des VM à créer
├── scripts/
│   ├── generate.py          # inventaire + profils + templates -> output/
│   └── deploy.sh            # output/ -> ISO seed + virt-install --import
├── output/                  # fichiers générés (un dossier par VM)
│   ├── vm-web/
│   ├── vm-db/
│   └── vm-admin/
├── docs/
│   ├── Compte-rendu_TP2_CloudInit.docx
│   └── captures/
└── README.md
```

## Reproduire

```bash
# 1. Clé SSH dédiée (la clé privée reste sur la machine, hors dépôt)
ssh-keygen -t ed25519 -f ~/.ssh/bd2c_tp2 -C bd2c-tp2

# 2. Environnement Python
python3 -m venv .venv && source .venv/bin/activate
pip install Jinja2 PyYAML

# 3. Générer user-data / meta-data / network-config de chaque VM
python scripts/generate.py
find output -type f | sort

# 4. Déployer les trois VM (une ISO cidata par VM, disques indépendants)
./scripts/deploy.sh                 # ou : ./scripts/deploy.sh vm-web
```

Variables de `deploy.sh` : `TEMPLATE` (image de base), `MEMORY` (1024 Mio), `VCPUS` (1).

## Séparation données / template

| Élément | Rôle |
|---|---|
| `inventaire/vms.yaml` | Quelles VM, quel hostname, quel profil |
| `profiles/*.yaml` | Paquets et service de chaque rôle |
| `templates/*.j2` | Structure commune du cloud-config (variables + boucle `for`) |
| `scripts/generate.py` | Assemble le tout et vérifie que le YAML généré est valide |

Chaque VM reçoit un `instance-id` unique (`iid-<nom>`), sans quoi cloud-init ne
rejouerait pas la configuration du premier démarrage.

## Captures d'écran

Dans [`docs/captures/`](docs/captures/), nommées `E<exercice>-<n°>-<contenu>.png`
(`P-*` pour la préparation commune).

| Exercices | Contenu | Captures |
|---|---|---|
| Préparation | Paquets, libvirtd, réseau default | `P-*` |
| 1 | Architecture et datasource | `E01-*` |
| 2 – 4 | user-data, meta-data, ISO seed, première VM | `E02-*` à `E04-*` |
| 5 – 7 | SSH, réseau, nginx et motd | `E05-*` à `E07-*` |
| 8 – 10 | Profils, Jinja2, inventaire, génération | `E08-*` à `E10-*` |
| 11 | Erreur YAML volontaire, correction, diagnostic (logs, schéma) | `E11-*` |
| 12 | Mini-projet web / db / admin (hostname, cloud-init, réseau) | `E12-*` |

## Compte rendu

Réponses aux questions : [`docs/Compte-rendu_TP2_CloudInit.docx`](docs/Compte-rendu_TP2_CloudInit.docx).

## Sécurité

Aucune clé privée, aucune image disque ni ISO dans le dépôt. Les fichiers de `output/`
ne contiennent que la clé **publique**.
