#!/usr/bin/env bash
# À lancer en root sur la VM Mgnt (Debian 13, VLAN 60).
# Installe OpenTofu, Ansible et le runner GitHub, sous un compte sans droits d'admin.
set -euo pipefail

depot="${DEPOT:-https://github.com/Deezay10/Projet_B3}"
version_tofu="1.13.11"
version_runner="2.338.2" # se met à jour toute seule ensuite

[[ $EUID -eq 0 ]] || { echo "À lancer en root." >&2; exit 1; }

echo "Dans GitHub : Settings > Actions > Runners > New self-hosted runner."
echo "Copier la valeur affichée après --token (valable une heure)."
read -rsp "Jeton d'enregistrement : " jeton
echo

apt-get update
apt-get install -y ansible-core ca-certificates curl git jq openssh-client unzip

# OpenTofu, avec contrôle d'intégrité
dossier="$(mktemp -d)"
trap 'rm -rf "$dossier"' EXIT
cd "$dossier"
base="https://github.com/opentofu/opentofu/releases/download/v$version_tofu"
archive="tofu_${version_tofu}_linux_amd64.zip"
curl -fsSLO "$base/$archive"
curl -fsSLO "$base/tofu_${version_tofu}_SHA256SUMS"
sha256sum -c --ignore-missing "tofu_${version_tofu}_SHA256SUMS"
unzip -qo "$archive" tofu -d /usr/local/bin

# Compte dédié, sans sudo
id runner >/dev/null 2>&1 || useradd --create-home --shell /bin/bash runner
install -d -o runner -g runner -m 700 /home/runner/etat /home/runner/.ssh
if [[ ! -f /home/runner/.ssh/id_ed25519 ]]; then
  runuser -u runner -- ssh-keygen -q -t ed25519 -N "" -C "runner-github" -f /home/runner/.ssh/id_ed25519
fi

# Runner GitHub
install -d -o runner -g runner /home/runner/actions-runner
cd /home/runner/actions-runner
curl -fsSL "https://github.com/actions/runner/releases/download/v$version_runner/actions-runner-linux-x64-$version_runner.tar.gz" \
  | runuser -u runner -- tar xz
./bin/installdependencies.sh
runuser -u runner -- ./config.sh --unattended --replace \
  --url "$depot" --token "$jeton" --name "$(hostname -s)" --labels proxmox
./svc.sh install runner
./svc.sh start

echo
echo "Runner installé. Il doit apparaître « Idle » dans Settings > Actions > Runners."
