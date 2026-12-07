#!/usr/bin/env bash
# À lancer UNE fois, en root, sur prx1 (cluster déjà créé).
# Crée un compte Proxmox limité : il ne gère que les VM du pool « projet-b3 ».
# Il ne peut donc supprimer ni l'AD, ni Mgnt, ni les modèles.
set -euo pipefail

stockage="${STOCKAGE:-vmdata}" # nom du pool ZFS
compte="github@pve"

if pveum user list --output-format json | grep -q "\"$compte\""; then
  echo "Le compte $compte existe déjà : rien à faire."
  exit 0
fi

pveum pool add projet-b3 --comment "VM créées par GitHub Actions"
pveum pool add modeles --comment "Modèles de VM"

pveum role add GitHubDeploy --privs "Pool.Allocate,Pool.Audit,VM.Allocate,VM.Audit,VM.Clone,VM.Config.CDROM,VM.Config.CPU,VM.Config.Cloudinit,VM.Config.Disk,VM.Config.HWType,VM.Config.Memory,VM.Config.Network,VM.Config.Options,VM.GuestAgent.Audit,VM.Migrate,VM.PowerMgmt"

pveum user add "$compte" --comment "Déploiement depuis GitHub Actions"

# Lecture seule partout, écriture uniquement là où c'est nécessaire
pveum acl modify / --users "$compte" --roles PVEAuditor
pveum acl modify /pool/projet-b3 --users "$compte" --roles GitHubDeploy
pveum acl modify /pool/modeles --users "$compte" --roles PVETemplateUser
pveum acl modify "/storage/$stockage" --users "$compte" --roles PVEDatastoreUser
pveum acl modify /sdn/zones/localnetwork --users "$compte" --roles PVESDNUser

echo
echo "Jeton créé. Il ne sera plus jamais affiché : le copier maintenant."
echo "Dans GitHub, secret PROXMOX_VE_API_TOKEN, sous cette forme :"
echo "    $compte!deploy=<la valeur « value » ci-dessous>"
echo
pveum user token add "$compte" deploy --privsep 0
