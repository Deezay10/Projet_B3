# Les VM réellement déployées. On commence par une seule VM de test.
# Quand elle marche, copier ici les VM de plan-complet.tfvars.exemple.

vms = {
  "test-1" = { id = 2099, noeud = "prx1", vlan = 20, ip = "10.20.0.99", coeurs = 1, ram = 1024, disque = 10, groupes = ["docker"] }
}
