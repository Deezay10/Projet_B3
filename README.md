# Projet_B3 : déploiement automatique sur Proxmox

On décrit les VM dans ce dépôt, on clique sur un bouton dans GitHub, et elles sont créées puis configurées sur le cluster Proxmox.

```mermaid
flowchart LR
  A[Équipe] -->|push, puis bouton Run workflow| B[GitHub]
  C[Runner sur Mgnt<br>VLAN 60] -->|demande s'il y a du travail<br>HTTPS sortant| B
  C -->|OpenTofu, port 8006| D[PRX1, PRX2, PRX3]
  C -->|Ansible, SSH| E[VM Debian 13]
```

Le runner appelle GitHub, jamais l'inverse : aucun port à ouvrir, pas besoin de VPN pour déployer.

## Avant de commencer

- **Le dépôt doit être privé.** Avec un runner chez soi, un dépôt public permettrait à un inconnu d'exécuter du code dans l'infra.
- Le cluster Proxmox existe (KAN-55), avec un pool ZFS nommé `vmdata` sur les trois noeuds (KAN-56) et un pont `vmbr0` compatible VLAN (KAN-54).
- La VM Mgnt (KAN-82) est créée **à la main** en Debian 13 : le runner tourne dessus, il ne doit pas pouvoir se supprimer.
- OPNsense laisse passer ces flux depuis Mgnt (KAN-39) :

| Destination | Port | Pourquoi |
|---|---|---|
| Internet | 443 | GitHub, OpenTofu |
| PRX1, PRX2, PRX3 | 8006 | Créer les VM |
| VM des VLAN 20, 30 et 40 | 22 | Les configurer |

Les VM doivent aussi pouvoir sortir sur Internet (80 et 443) pour installer leurs paquets.

## Installation, une seule fois

1. **Sur prx1**, en root : `bash scripts/1-preparer-proxmox.sh`. Noter le jeton affiché.
2. **Sur prx1, prx2 et prx3**, en root : `bash scripts/2-creer-modele-debian.sh`
3. **Dans GitHub**, Settings > Secrets and variables > Actions :
   - onglet Secrets : `PROXMOX_VE_API_TOKEN` = `github@pve!deploy=...`
   - onglet Variables : `PROXMOX_VE_ENDPOINT` = `https://<IP de prx1>:8006/`
4. **Sur Mgnt**, en root : `bash scripts/3-installer-runner.sh`
5. **Dans GitHub**, onglet Actions : lancer **2 - Tester le runner**. Les trois noeuds doivent s'afficher `online`.

## Utilisation

1. Modifier `tofu/vms.auto.tfvars` dans une branche, ouvrir une pull request, la faire relire, la fusionner.
2. Onglet Actions > **3 - Déployer** > Run workflow, avec `simuler` : le résumé montre ce qui va changer.
3. Relancer avec `deployer`.

Le déploiement se bloque si une VM devait être supprimée ou remplacée, sauf si la case « Autoriser la suppression » est cochée.

Commencer avec la VM `test-1`, puis reprendre les VM de `tofu/plan-complet.tfvars.exemple`.

## Ce qu'il y a dans le dépôt

| Dossier | Rôle |
|---|---|
| `.github/workflows` | Les trois workflows : vérifier, tester le runner, déployer |
| `tofu` | La liste des VM et leur création sur Proxmox |
| `ansible` | La configuration des VM : socle commun, Docker |
| `scripts` | L'installation du jeton, des modèles et du runner |

## Règles de sécurité

- Aucun mot de passe, clé ou jeton dans Git : secrets GitHub ou Vaultwarden.
- Le jeton Proxmox ne gère que les VM du pool `projet-b3` : il ne peut toucher ni à l'AD, ni à Mgnt.
- Toute personne qui peut écrire dans ce dépôt peut agir sur l'infra : le limiter à l'équipe, avec la double authentification sur chaque compte GitHub.
- Sauvegarder Mgnt dans PBS : le dossier `/home/runner/etat` contient la liste de ce qui a été créé.
