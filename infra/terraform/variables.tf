variable "project_name" {
  description = "Project identifier for Azure resource names."
  type        = string
  default     = "intellidocs"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Primary Azure region."
  type        = string
  default     = "germanywestcentral"
}

variable "postgresql_administrator_login" {
  description = "PostgreSQL administrator login."
  type        = string
  default     = "intellidocsadmin"
}

variable "postgresql_administrator_password" {
  description = "PostgreSQL administrator password."
  type        = string
  sensitive   = true

  validation {
    condition     = length(var.postgresql_administrator_password) >= 12
    error_message = "PostgreSQL administrator password must contain at least 12 characters."
  }
}

variable "postgresql_sku_name" {
  description = "PostgreSQL compute SKU."
  type        = string
  default     = "B_Standard_B1ms"
}

variable "postgresql_storage_mb" {
  description = "PostgreSQL storage allocation."
  type        = number
  default     = 32768
}

variable "tags" {
  description = "Additional tags applied to Azure resources."
  type        = map(string)
  default     = {}
}

variable "postgresql_location" {
  description = "PostgreSQL region. May differ from the primary region due to subscription restrictions."
  type        = string
  default     = "westeurope"
}

variable "postgresql_zone" {
  description = "PostgreSQL availability zone."
  type        = string
  default     = "3"
}

variable "deploy_application_container_apps" {
  description = "Whether to deploy the IntelliDocs API and human-review portal Container Apps."
  type        = bool
  default     = false
}

variable "api_container_image" {
  description = "API container image reference."
  type        = string
  default     = "mcr.microsoft.com/dotnet/samples:aspnetapp"
}

variable "review_portal_container_image" {
  description = "Review portal container image reference."
  type        = string
  default     = "mcr.microsoft.com/dotnet/samples:aspnetapp"
}

variable "worker_container_image" {
  description = "Worker container image reference."
  type        = string
  default     = "mcr.microsoft.com/dotnet/samples:aspnetapp"
}

variable "postgresql_connection_string_key_vault_secret_id" {
  description = "Versionless Key Vault secret ID for the PostgreSQL connection string. Required for application deployment."
  type        = string
  default     = ""

  validation {
    condition = (
      !var.deploy_application_container_apps ||
      length(trimspace(var.postgresql_connection_string_key_vault_secret_id)) > 0
    )

    error_message = "postgresql_connection_string_key_vault_secret_id must be supplied when application Container Apps are deployed."
  }
}

variable "virtual_network_address_space" {
  description = "Virtual network address space."
  type        = string
  default     = "10.40.0.0/16"
}

variable "container_apps_subnet_address_prefix" {
  description = "Container Apps infrastructure subnet."
  type        = string
  default     = "10.40.0.0/23"
}

variable "private_endpoints_subnet_address_prefix" {
  description = "Private Endpoint subnet."
  type        = string
  default     = "10.40.2.0/24"
}
