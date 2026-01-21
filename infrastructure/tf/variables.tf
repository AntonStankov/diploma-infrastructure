variable "resources_suffix" {
  description = "Suffix to append to resource names to ensure uniqueness"
  type        = string
  default     = "anton" 
}

variable "resource_group_name" {
  description = "The name of the resource group"
  type        = string
  default     = "rg-anton"
}

variable "location" {
  description = "The Azure region where resources will be created"
  type        = string
  default     = "East US"
}

variable "cluster_name" {
  description = "The name of the AKS cluster"
  type        = string
  default     = "aks-cluster"
}

variable "dns_prefix" {
  description = "DNS prefix for the AKS cluster"
  type        = string
  default     = "aks-cluster"
}

variable "node_count" {
  description = "Number of nodes in the default node pool"
  type        = number
  default     = 2
}

variable "vm_size" {
  description = "Size of the VMs in the default node pool"
  type        = string
  default     = "standard_a4_v2"
}

variable "environment" {
  description = "Environment name (e.g., dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "aks-demo"
}

variable "subscribtion_id" {
  description = "The Azure Subscription ID"
  type        = string
}

variable "network_plugin" {
  description = "The network plugin to use for the AKS cluster"
  type        = string
  default     = "azure"
}

variable "db_admin_username" {
  description = "Database administrator username"
  type        = string
  default     = "pgadmin"
}

variable "db_admin_password" {
  description = "Database administrator password"
  type        = string
  sensitive   = true
}

variable "db_version" {
  description = "PostgreSQL major version"
  type        = string
  default     = "13"
}

variable "db_sku_name" {
  description = "PostgreSQL Flexible Server SKU name"
  type        = string
  default     = "B_Standard_B2s"
}

variable "db_name" {
  description = "Name of the PostgreSQL database"
  type = string
  default = "appdb"
}

variable "storage_mb" {
  description = "Storage of the flexible server"
  type = number
  default = 32768
}

variable "grafana_admin_user_object_id" {
  description = "Object ID of the user to grant Grafana Admin access to"
  type        = string
  sensitive   = true
}