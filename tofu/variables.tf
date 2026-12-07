variable "vms" {
  description = "VM Debian à créer. La clé est le nom de la VM."
  type = map(object({
    id      = number       # numéro unique dans Proxmox
    noeud   = string       # prx1, prx2 ou prx3
    vlan    = number       # 20, 30, 40...
    ip      = string       # adresse fixe, sans le /24
    coeurs  = number       # vCPU
    ram     = number       # Mo
    disque  = number       # Go
    groupes = list(string) # groupes Ansible : docker, bdd...
  }))

  validation {
    condition     = length(distinct([for v in var.vms : v.id])) == length(var.vms)
    error_message = "Deux VM ont le même id."
  }

  validation {
    condition     = length(distinct([for v in var.vms : v.ip])) == length(var.vms)
    error_message = "Deux VM ont la même adresse IP."
  }

  validation {
    condition     = alltrue([for v in var.vms : startswith(v.ip, "10.${v.vlan}.0.")])
    error_message = "Une IP ne correspond pas à son VLAN : le VLAN X utilise 10.X.0.0/24."
  }

  validation {
    condition     = alltrue([for v in var.vms : contains(["prx1", "prx2", "prx3"], v.noeud)])
    error_message = "Le noeud doit être prx1, prx2 ou prx3."
  }
}

variable "modeles" {
  description = "Numéro du modèle Debian 13 sur chaque noeud (voir scripts/2-creer-modele-debian.sh)."
  type        = map(number)
  default = {
    prx1 = 9001
    prx2 = 9002
    prx3 = 9003
  }
}

variable "cle_ssh_publique" {
  description = "Clé publique du runner, posée sur chaque VM pour Ansible."
  type        = string
}

variable "stockage" {
  description = "Nom du pool ZFS, identique sur les trois noeuds."
  type        = string
  default     = "vmdata"
}

variable "pont" {
  description = "Pont réseau Proxmox compatible VLAN."
  type        = string
  default     = "vmbr0"
}

variable "pool" {
  description = "Pool Proxmox que le jeton a le droit de gérer."
  type        = string
  default     = "projet-b3"
}
