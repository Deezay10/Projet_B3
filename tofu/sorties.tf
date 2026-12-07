# Inventaire lu par Ansible, généré à partir de la liste des VM
output "inventaire" {
  value = {
    all = {
      hosts = {
        for nom, v in var.vms : nom => { ansible_host = v.ip }
      }
      children = {
        for g in distinct(flatten([for v in var.vms : v.groupes])) : g => {
          hosts = { for nom, v in var.vms : nom => {} if contains(v.groupes, g) }
        }
      }
    }
  }
}
