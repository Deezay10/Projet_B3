resource "proxmox_virtual_environment_vm" "debian" {
  for_each = var.vms

  name      = each.key
  vm_id     = each.value.id
  node_name = each.value.noeud
  pool_id   = var.pool
  tags      = sort(concat(["tofu"], each.value.groupes))

  on_boot         = true
  stop_on_destroy = true
  scsi_hardware   = "virtio-scsi-single"

  clone {
    vm_id = var.modeles[each.value.noeud]
    full  = true
  }

  # L'agent est installé ensuite par Ansible : on ne l'attend pas ici.
  agent {
    enabled = true
    wait_for_ip {
      disabled = true
    }
  }

  cpu {
    cores = each.value.coeurs
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = each.value.ram
  }

  disk {
    interface    = "scsi0"
    datastore_id = var.stockage
    size         = each.value.disque
    discard      = "on"
    iothread     = true
  }

  network_device {
    bridge  = var.pont
    vlan_id = each.value.vlan
  }

  operating_system {
    type = "l26"
  }

  serial_device {}

  initialization {
    datastore_id = var.stockage

    ip_config {
      ipv4 {
        address = "${each.value.ip}/24"
        gateway = "10.${each.value.vlan}.0.254"
      }
    }

    # OPNsense (Unbound) répond aux requêtes DNS de chaque VLAN
    dns {
      servers = ["10.${each.value.vlan}.0.254"]
    }

    user_account {
      username = "deploy"
      keys     = [trimspace(var.cle_ssh_publique)]
    }
  }

  lifecycle {
    # Ne pas retirer : la HA Proxmox peut déplacer une VM sur un autre noeud.
    # Sans cette ligne, OpenTofu voudrait la détruire pour la recréer à sa place.
    ignore_changes = [node_name, clone]
  }
}
