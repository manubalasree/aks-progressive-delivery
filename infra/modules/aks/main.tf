terraform {
  required_version = ">= 1.6, < 2.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscription_id
}

data "azurerm_client_config" "current" {}

locals {
  name = "aks-argo-${var.name_suffix}-${var.environment}"
  entra_admin_roles = var.entra_admin_object_id == "" ? toset([]) : toset([
    "Azure Kubernetes Service Cluster User Role",
    "Azure Kubernetes Service RBAC Cluster Admin",
  ])
  tags = {
    project     = "aks-argo-lab"
    environment = var.environment
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-${local.name}"
  location = var.location
  tags     = local.tags
}

resource "azurerm_kubernetes_cluster" "lab" {
  name                   = local.name
  location               = azurerm_resource_group.lab.location
  resource_group_name    = azurerm_resource_group.lab.name
  dns_prefix             = local.name
  sku_tier               = "Free"
  kubernetes_version     = var.kubernetes_version
  local_account_disabled = var.entra_admin_object_id != ""

  dynamic "azure_active_directory_role_based_access_control" {
    for_each = var.entra_admin_object_id == "" ? [] : [var.entra_admin_object_id]
    content {
      tenant_id          = data.azurerm_client_config.current.tenant_id
      azure_rbac_enabled = true
    }
  }

  default_node_pool {
    name                 = "system"
    vm_size              = var.vm_size
    node_count           = var.node_count
    zones                = var.node_zones
    max_pods             = 50
    os_disk_size_gb      = 64
    orchestrator_version = var.kubernetes_version
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    load_balancer_sku   = "standard"
    outbound_type       = "loadBalancer"
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = cidrhost(var.service_cidr, 10)
  }

  tags = local.tags
}

resource "azurerm_role_assignment" "entra_admin" {
  for_each = local.entra_admin_roles

  scope                = azurerm_kubernetes_cluster.lab.id
  role_definition_name = each.value
  principal_id         = var.entra_admin_object_id
  principal_type       = "User"
}
