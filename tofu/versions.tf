terraform {
  required_version = ">= 1.9"

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.125.1"
    }
  }

  # L'état (la liste de ce qui a été créé) reste sur le runner.
  # Son chemin est donné par le workflow 3-deployer.
  backend "local" {}
}

# L'adresse et le jeton viennent des variables d'environnement
# PROXMOX_VE_ENDPOINT et PROXMOX_VE_API_TOKEN.
provider "proxmox" {
  insecure = true # certificat auto-signé de Proxmox
}
