terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = var.subscribtion_id
  resource_provider_registrations = "none"
}
 
resource "azurerm_resource_group" "rg" {
  name     = "rg-${var.resources_suffix}"
  location = "West Europe"
}

resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-${var.resources_suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  address_space       = ["10.0.0.0/16"]
}

resource "azurerm_subnet" "subnet" {
  name                 = "subnet-${var.resources_suffix}"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.0.0/25"]
}

# Database subnet with delegation for PostgreSQL Flexible Server
resource "azurerm_subnet" "db_subnet" {
  name                 = "snet-db-${var.resources_suffix}"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/26"]

  delegation {
    name = "postgres_delegation"
    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/action"
      ]
    }
  }
}

# Private DNS zone for PostgreSQL
resource "azurerm_private_dns_zone" "postgres" {
  name                = "privatelink.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.rg.name

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}
 
# Link Private DNS zone to VNet
resource "azurerm_private_dns_zone_virtual_network_link" "postgres_link" {
  name                  = "postgres-dns-link"
  resource_group_name   = azurerm_resource_group.rg.name
  private_dns_zone_name = azurerm_private_dns_zone.postgres.name
  virtual_network_id    = azurerm_virtual_network.vnet.id


  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "azurerm_kubernetes_cluster" "aks-cluster" {
  name                = "${var.cluster_name}-${var.resources_suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_prefix          = var.dns_prefix

  default_node_pool {
    name       = "np${var.resources_suffix}"
    node_count = var.node_count
    vm_size    = var.vm_size
    vnet_subnet_id = azurerm_subnet.subnet.id
  }

  identity {
    type = "SystemAssigned"
  }

  network_profile {
    network_plugin = var.network_plugin
    load_balancer_sku = "standard"
    service_cidr = "172.16.0.0/16"
    dns_service_ip = "172.16.0.10"
  }

  oms_agent {
    log_analytics_workspace_id = azurerm_log_analytics_workspace.la.id
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

data "azurerm_container_registry" "acr" {
  name                = "antoncr"
  resource_group_name = "anton"
}

resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = data.azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.aks-cluster.kubelet_identity[0].object_id
}



# PostgreSQL Flexible Server (Private)
resource "azurerm_postgresql_flexible_server" "postgres" {
  name                   = "pg-${var.resources_suffix}"
  resource_group_name    = azurerm_resource_group.rg.name
  location              = azurerm_resource_group.rg.location
  version               = var.db_version

  administrator_login    = var.db_admin_username
  administrator_password = var.db_admin_password


  delegated_subnet_id    = azurerm_subnet.db_subnet.id
  public_network_access_enabled = false
  private_dns_zone_id    = azurerm_private_dns_zone.postgres.id

  sku_name              = var.db_sku_name
  storage_mb            = var.storage_mb
  backup_retention_days = 7
  zone                  = "1"

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres_link]

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Create application database
resource "azurerm_postgresql_flexible_server_database" "appdb" {
  name      = var.db_name
  server_id = azurerm_postgresql_flexible_server.postgres.id
  collation = "en_US.utf8"
  charset   = "UTF8"
}

# Log Analytics Workspace for centralized logging
resource "azurerm_log_analytics_workspace" "la" {
  name                = "law-${var.resources_suffix}"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "azurerm_monitor_workspace" "prometheus" {
  name                = "amw-${var.resources_suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "azurerm_dashboard_grafana" "grafana" {
  name                = "grafana-${var.resources_suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  grafana_major_version = "11"
  sku                 = "Essential"

  identity {
    type = "SystemAssigned"
  }

  azure_monitor_workspace_integrations {
    resource_id = azurerm_monitor_workspace.prometheus.id
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# Get current user data for role assignment
data "azurerm_client_config" "current" {}

# Assign Grafana Admin role to specified user
resource "azurerm_role_assignment" "grafana_admin" {
  scope                = azurerm_dashboard_grafana.grafana.id
  role_definition_name = "Grafana Admin"
  principal_id         = var.grafana_admin_user_object_id
}

# Grant Grafana's managed identity access to read Prometheus data
resource "azurerm_role_assignment" "grafana_prometheus_reader" {
  scope                = azurerm_monitor_workspace.prometheus.id
  role_definition_name = "Monitoring Data Reader"
  principal_id         = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}

# Grant Grafana's managed identity access to the resource group (for discovery)
resource "azurerm_role_assignment" "grafana_resource_reader" {
  scope                = azurerm_resource_group.rg.id
  role_definition_name = "Monitoring Reader"
  principal_id         = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}

# Grant Grafana's managed identity access to Log Analytics workspace
resource "azurerm_role_assignment" "grafana_la_reader" {
  scope                = azurerm_log_analytics_workspace.la.id
  role_definition_name = "Log Analytics Reader"
  principal_id         = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}

# AKS Diagnostic Settings - send logs to Log Analytics
resource "azurerm_monitor_diagnostic_setting" "aks_diag" {
  name                       = "diag-aks-${var.resources_suffix}"
  target_resource_id         = azurerm_kubernetes_cluster.aks-cluster.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.la.id

  enabled_log {
    category = "kube-apiserver"
  }

  enabled_log {
    category = "kube-controller-manager"
  }

  enabled_log {
    category = "kube-scheduler"
  }

  enabled_log {
    category = "kube-audit"
  }

  enabled_log {
    category = "cluster-autoscaler"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

# PostgreSQL Diagnostic Settings - send logs to Log Analytics
resource "azurerm_monitor_diagnostic_setting" "postgres_diag" {
  name                       = "diag-postgres-${var.resources_suffix}"
  target_resource_id         = azurerm_postgresql_flexible_server.postgres.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.la.id

  enabled_log {
    category = "PostgreSQLLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

# Grafana Diagnostic Settings - send logs to Log Analytics
resource "azurerm_monitor_diagnostic_setting" "grafana_diag" {
  name                       = "diag-grafana-${var.resources_suffix}"
  target_resource_id         = azurerm_dashboard_grafana.grafana.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.la.id

  enabled_log {
    category = "GrafanaLoginEvents"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}
 
resource "azurerm_monitor_data_collection_endpoint" "prometheus" {
  name                = "dce-${var.resources_suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  kind                = "Linux"

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "azurerm_monitor_data_collection_rule" "prometheus" {
  name                = "dcr-${var.resources_suffix}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location

  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.prometheus.id

  destinations {
    monitor_account {
      monitor_account_id = azurerm_monitor_workspace.prometheus.id
      name              = "MonitoringAccount1"
    }
  }

  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["MonitoringAccount1"]
  }

  data_sources {
    prometheus_forwarder {
      streams = ["Microsoft-PrometheusMetrics"]
      name    = "PrometheusDataSource"
    }
  }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

resource "azurerm_monitor_data_collection_rule_association" "prometheus_aks" {
  name                    = "dcra-${var.resources_suffix}"
  target_resource_id      = azurerm_kubernetes_cluster.aks-cluster.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.prometheus.id
}