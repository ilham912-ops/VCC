#!/usr/bin/env python3
"""Génère user-data, meta-data et network-config de chaque VM de l'inventaire.

Entrées : inventaire/vms.yaml + profiles/<profil>.yaml + templates/*.j2
Sortie  : output/<nom-vm>/{user-data,meta-data,network-config}

Clé publique : ~/.ssh/bd2c_tp2.pub (ou variable SSH_PUBKEY_FILE).
Seule la clé PUBLIQUE est lue : aucune clé privée n'entre dans le dépôt.
"""
import os
from pathlib import Path

import yaml
from jinja2 import Environment, FileSystemLoader

BASE_DIR = Path(__file__).resolve().parent.parent

env = Environment(
    loader=FileSystemLoader(BASE_DIR / "templates"),
    trim_blocks=True,
    lstrip_blocks=True,
)
user_tpl = env.get_template("user-data.j2")
net_tpl = env.get_template("network-config.j2")

with open(BASE_DIR / "inventaire" / "vms.yaml") as f:
    inventory = yaml.safe_load(f)

key_file = Path(os.environ.get("SSH_PUBKEY_FILE", Path.home() / ".ssh" / "bd2c_tp2.pub"))
if not key_file.is_file():
    raise SystemExit(f"Clé publique introuvable : {key_file}")
ssh_key = key_file.read_text().strip()

for vm in inventory["vms"]:
    with open(BASE_DIR / "profiles" / f"{vm['profile']}.yaml") as f:
        profile = yaml.safe_load(f)

    data = {"service": None, "ip": None, **vm, **profile, "ssh_public_key": ssh_key}

    user_data = user_tpl.render(**data)
    network = net_tpl.render(**data)
    yaml.safe_load(user_data)      # vérifie que le YAML généré est valide
    yaml.safe_load(network)

    out = BASE_DIR / "output" / vm["name"]
    out.mkdir(parents=True, exist_ok=True)
    (out / "user-data").write_text(user_data)
    (out / "network-config").write_text(network)
    # instance-id unique par VM (cloud-init ne rejoue pas le 1er boot sinon)
    (out / "meta-data").write_text(
        f"instance-id: iid-{vm['name']}\nlocal-hostname: {vm['hostname']}\n"
    )
    print(f"Configuration générée : {out}")

print("Génération terminée.")
