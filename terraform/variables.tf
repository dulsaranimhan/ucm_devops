variable "prefix" {
  description = "Name prefix for all Azure resources"
  type        = string
  default     = "ucm"
}

variable "location" {
  description = "Azure region (Azure for Students only allows a few regions)"
  type        = string
  default     = "koreacentral"
}

variable "vm_size" {
  description = "VM size. Standard_B1s and Standard_B2ats_v2 give SkuNotAvailable in koreacentral on Azure for Students"
  type        = string
  default     = "Standard_B2s_v2"
}

variable "admin_username" {
  description = "Linux admin user on the VM"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key used to log in to the VM"
  type        = string
  default     = "~/.ssh/ucm_azure.pub"
}

variable "allowed_ssh_cidr" {
  description = "Source address range allowed to use SSH (port 22)"
  type        = string
  default     = "*"
}

variable "repo_url" {
  description = "Git repository that the VM clones"
  type        = string
  default     = "https://github.com/dulsaranimhan/ucm_devops.git"
}

variable "repo_branch" {
  description = "Branch that the VM deploys"
  type        = string
  default     = "frontend"
}

variable "mysql_root_password" {
  description = "MySQL root password (same value as the Jenkins credential ucm-mysql-root-password)"
  type        = string
  sensitive   = true
}

variable "jwt_secret" {
  description = "JWT signing secret (same value as the Jenkins credential ucm-jwt-secret)"
  type        = string
  sensitive   = true
}

variable "tags" {
  description = "Tags added to every resource"
  type        = map(string)
  default = {
    Project     = "UCM"
    Environment = "Dev"
    ManagedBy   = "Terraform"
  }
}
