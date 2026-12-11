include "root" {
  path = find_in_parent_folders("root.hcl")
}

terraform {
  source = "../../modules/aks"
}

inputs = {
  environment        = "prod"
  kubernetes_version = "1.35"
  pod_cidr           = "10.245.0.0/16"
  service_cidr       = "10.1.0.0/16"
  entra_admin_object_id = "964e23a7-8f42-47ae-83e8-57bd20efc88a"
}
