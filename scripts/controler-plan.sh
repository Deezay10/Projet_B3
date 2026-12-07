#!/usr/bin/env bash
# Résume les changements prévus et bloque le déploiement si une VM serait supprimée.
# Utilisé par le workflow 3-deployer.
set -euo pipefail

plan="${1:?Usage : controler-plan.sh plan.json}"
resume="${GITHUB_STEP_SUMMARY:-/dev/stdout}"

lister() { # $1 = filtre jq sur la liste des actions
  jq -r "[.resource_changes[]? | select(.change.actions | $1) | .index // .address] | join(\", \")" "$plan"
}

crees="$(lister '. == ["create"]')"
modifies="$(lister '. == ["update"]')"
supprimes="$(lister 'index("delete") != null')"

{
  echo "### Changements prévus"
  echo
  echo "| | VM |"
  echo "|---|---|"
  echo "| Créées | ${crees:-aucune} |"
  echo "| Modifiées | ${modifies:-aucune} |"
  echo "| Supprimées ou remplacées | ${supprimes:-aucune} |"
} >> "$resume"

if [[ -z "$supprimes" ]]; then
  exit 0
fi

if [[ "${ACTION:-}" == "simuler" || "${AUTORISER_SUPPRESSION:-false}" == "true" ]]; then
  echo "::warning::VM supprimées ou remplacées : $supprimes"
  exit 0
fi

echo "::error::Déploiement bloqué, ces VM seraient supprimées ou remplacées : $supprimes. Si c'est voulu, relancer en cochant « Autoriser la suppression »."
exit 1
