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
}
