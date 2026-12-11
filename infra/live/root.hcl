locals {
  state_path = "${get_original_terragrunt_dir()}/terraform.tfstate"
}

generate "backend" {
  path      = "backend.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    terraform {
      backend "local" {
        path = ${jsonencode(local.state_path)}
      }
    }
  EOF
}

inputs = {
  subscription_id       = get_env("ARM_SUBSCRIPTION_ID")
  entra_admin_object_id = get_env("AKS_ENTRA_ADMIN_OBJECT_ID")
  location              = get_env("AKS_LOCATION", "canadacentral")
  name_suffix           = get_env("AKS_LAB_SUFFIX", "lab")
  vm_size               = "Standard_D4als_v7"
}
