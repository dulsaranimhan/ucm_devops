output "resource_group_name" {
  description = "Resource group that holds the UCM resources"
  value       = azurerm_resource_group.ucm.name
}

output "public_ip" {
  description = "Public IP address of the UCM VM"
  value       = azurerm_public_ip.ucm.ip_address
}

output "app_url" {
  description = "UCM frontend (ready about 10 minutes after the first apply)"
  value       = "http://${azurerm_public_ip.ucm.ip_address}:3000"
}

output "backend_health_url" {
  description = "Backend health check"
  value       = "http://${azurerm_public_ip.ucm.ip_address}:5001/health"
}

output "ssh_command" {
  description = "Log in to the VM"
  value       = "ssh -i ~/.ssh/ucm_azure ${var.admin_username}@${azurerm_public_ip.ucm.ip_address}"
}
