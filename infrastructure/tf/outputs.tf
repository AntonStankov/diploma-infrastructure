output "cluster_id" {
  description = "The Kubernetes Managed Cluster ID"
  value       = azurerm_kubernetes_cluster.aks-cluster.id
}

output "cluster_name" {
  description = "The name of the AKS cluster"
  value       = azurerm_kubernetes_cluster.aks-cluster.name
}

output "cluster_fqdn" {
  description = "The FQDN of the Azure Kubernetes Managed Cluster"
  value       = azurerm_kubernetes_cluster.aks-cluster.fqdn
}

output "kube_config" {
  description = "Raw Kubernetes config to be used by kubectl and other compatible tools"
  value       = azurerm_kubernetes_cluster.aks-cluster.kube_config_raw
  sensitive = true
}

output "resource_group_name" {
  description = "The name of the resource group"
  value       = azurerm_resource_group.rg.name
}

output "location" {
  description = "The location where resources were created"
  value       = azurerm_resource_group.rg.location
}

# Database outputs
output "postgres_server_name" {
  description = "The name of the PostgreSQL Flexible Server"
  value       = azurerm_postgresql_flexible_server.postgres.name
}

output "postgres_fqdn" {
  description = "The FQDN of the PostgreSQL Flexible Server"
  value       = azurerm_postgresql_flexible_server.postgres.fqdn
}

output "postgres_database_name" {
  description = "The name of the application database"
  value       = azurerm_postgresql_flexible_server_database.appdb.name
}

output "postgres_connection_string" {
  description = "PostgreSQL connection string for applications"
  value       = "postgresql://${var.db_admin_username}@${azurerm_postgresql_flexible_server.postgres.name}:${var.db_admin_password}@${azurerm_postgresql_flexible_server.postgres.fqdn}:5432/${azurerm_postgresql_flexible_server_database.appdb.name}?sslmode=require"
  sensitive   = true
}

# Monitoring outputs
output "prometheus_workspace_id" {
  description = "The ID of the Azure Monitor Workspace (Prometheus)"
  value       = azurerm_monitor_workspace.prometheus.id
}

output "grafana_endpoint" {
  description = "The endpoint URL of the Azure Managed Grafana instance"
  value       = azurerm_dashboard_grafana.grafana.endpoint
}

output "grafana_id" {
  description = "The ID of the Azure Managed Grafana instance"
  value       = azurerm_dashboard_grafana.grafana.id
}

output "data_collection_rule_id" {
  description = "The ID of the Data Collection Rule for Prometheus"
  value       = azurerm_monitor_data_collection_rule.prometheus.id
}

# Log Analytics outputs
output "log_analytics_workspace_id" {
  description = "The ID of the Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.la.id
}

output "log_analytics_workspace_name" {
  description = "The name of the Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.la.name
}

output "log_analytics_workspace_primary_shared_key" {
  description = "The primary shared key for the Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.la.primary_shared_key
  sensitive   = true
}