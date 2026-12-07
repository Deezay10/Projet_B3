#!/usr/bin/env bash
# À lancer en root sur CHAQUE noeud (prx1, prx2, prx3), après 1-preparer-proxmox.sh.
# Crée le modèle Debian 13 : 9001 sur prx1, 9002 sur prx2, 9003 sur prx3.
set -euo pipefail

stockage="${STOCKAGE:-vmdata}"
pont="${PONT:-vmbr0}"
noeud="$(hostname -s)"

case "$noeud" in
  prx1) id=9001 ;;
  prx2) id=9002 ;;
  prx3) id=9003 ;;
  *) echo "Ce serveur s'appelle « $noeud » : prx1, prx2 ou prx3 attendu." >&2; exit 1 ;;
esac

if qm status "$id" >/dev/null 2>&1; then
  echo "Le modèle $id existe déjà."
  exit 0
fi

url="https://cloud.debian.org/images/cloud/trixie/latest"
image="debian-13-genericcloud-amd64.qcow2"
dossier="$(mktemp -d)"
trap 'rm -rf "$dossier"' EXIT
cd "$dossier"

wget -q --show-progress "$url/$image"
wget -q "$url/SHA512SUMS"
grep " $image\$" SHA512SUMS | sha512sum -c -

qm create "$id" --name "modele-debian13-$noeud" --pool modeles --ostype l26 \
  --cores 1 --memory 1024 --cpu x86-64-v2-AES --agent enabled=1 \
  --scsihw virtio-scsi-single --net0 "virtio,bridge=$pont" \
  --serial0 socket --vga serial0
qm set "$id" --scsi0 "$stockage:0,import-from=$dossier/$image,discard=on,iothread=1"
qm set "$id" --ide2 "$stockage:cloudinit" --boot order=scsi0
qm template "$id"

echo "Modèle $id prêt sur $noeud."
