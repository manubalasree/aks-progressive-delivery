variable "subscription_id" {
  description = "Azure subscription ID selected in the CLI."
  type        = string
}

variable "name_suffix" {
  description = "Subscription-unique qualifier for the lab cluster names."
  type        = string
  default     = "lab"

  validation {
    condition     = can(regex("^[a-z0-9]{1,12}$", var.name_suffix))
    error_message = "Use 1 to 12 lowercase letters or digits."
  }
}

variable "environment" {
  description = "Environment name, used in Azure names and tags."
  type        = string
}

variable "location" {
  description = "Azure region for the lab."
  type        = string
  default     = "canadacentral"
}

variable "vm_size" {
  description = "AKS system node VM SKU."
  type        = string
  default     = "Standard_D4als_v7"
}

variable "node_count" {
  description = "Number of system pool nodes."
  type        = number
  default     = 2

  validation {
    condition     = var.node_count >= 2 && floor(var.node_count) == var.node_count
    error_message = "The system pool requires at least two nodes."
  }
}

variable "kubernetes_version" {
  description = "Optional Kubernetes version. Null lets AKS select its regional default."
  type        = string
  default     = null
}

variable "node_zones" {
  description = "Availability zones for the system node pool. Null uses regional placement."
  type        = list(string)
  default     = null
}

variable "entra_admin_object_id" {
  description = "Microsoft Entra user object ID for optional cluster-scoped admin access. An empty string leaves Entra integration disabled."
  type        = string
  default     = ""
  nullable    = false

  validation {
    condition     = var.entra_admin_object_id == "" || can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.entra_admin_object_id))
    error_message = "Use the Microsoft Entra user's object ID (a UUID) or leave it empty."
  }
}

variable "pod_cidr" {
  description = "CIDR allocated to Azure CNI Overlay pods."
  type        = string
}

variable "service_cidr" {
  description = "CIDR allocated to Kubernetes ClusterIP Services."
  type        = string
}
