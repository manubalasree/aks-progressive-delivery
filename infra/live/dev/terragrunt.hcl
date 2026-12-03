include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../modules/aks"
}

inputs = {
  environment           = "dev"
  kubernetes_version    = "1.35"
  node_zones            = ["2", "3"]
  vm_size               = "Standard_D4als_v7"
  pod_cidr              = "10.244.0.0/16"
  service_cidr          = "10.0.0.0/16"
  entra_admin_object_id = "964e23a7-8f42-47ae-83e8-57bd20efc88a"
}
