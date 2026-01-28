variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
  default     = "rg-ai-gateway"
}

variable "subscription_id" {
  description = "Subscription ID used by the azurerm provider"
  type        = string
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "openai_location" {
  description = "Azure region for OpenAI service (must support Azure OpenAI)"
  type        = string
  default     = "eastus"
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    Environment = "Development"
    Project     = "AI-Gateway"
    ManagedBy   = "Terraform"
  }
}

# Microsoft Foundry Hub Variables
variable "ai_foundry_hub_name" {
  description = "Name of the Microsoft Foundry Hub"
  type        = string
  default     = "ai-foundry-hub"
}

variable "ai_foundry_project_name" {
  description = "Name of the Microsoft Foundry Project"
  type        = string
  default     = "ai-foundry-project"
}

variable "storage_account_name" {
  description = "Name of the storage account (must be globally unique, 3-24 chars, lowercase alphanumeric)"
  type        = string
  default     = "staifoundry"
}

variable "key_vault_name" {
  description = "Name of the Key Vault (must be globally unique, 3-24 chars)"
  type        = string
  default     = "kv-ai-foundry"
}

variable "app_insights_name" {
  description = "Name of Application Insights"
  type        = string
  default     = "appi-ai-foundry"
}

variable "log_analytics_name" {
  description = "Name of Log Analytics Workspace"
  type        = string
  default     = "log-ai-foundry"
}

variable "public_network_access" {
  description = "Enable public network access for Microsoft Foundry (Enabled or Disabled)"
  type        = string
  default     = "Enabled"

  validation {
    condition     = contains(["Enabled", "Disabled"], var.public_network_access)
    error_message = "public_network_access must be either 'Enabled' or 'Disabled'"
  }
}

# Azure OpenAI Variables
variable "openai_account_name" {
  description = "Name of the Azure OpenAI account (must be globally unique)"
  type        = string
  default     = "openai-ai-gateway"
}

variable "gpt4o_deployment_name" {
  description = "Deployment name for GPT-4o model"
  type        = string
  default     = "gpt-4o"
}

variable "gpt4o_model_name" {
  description = "Model name for GPT-4o"
  type        = string
  default     = "gpt-4o"
}

variable "gpt4o_model_version" {
  description = "Model version for GPT-4o"
  type        = string
  default     = "2024-11-20"
}

variable "gpt4o_capacity" {
  description = "Token capacity (TPM in thousands) for GPT-4o deployment"
  type        = number
  default     = 30
}

variable "gpt4o_mini_deployment_name" {
  description = "Deployment name for GPT-4o-mini model"
  type        = string
  default     = "gpt-4o-mini"
}

variable "gpt4o_mini_model_name" {
  description = "Model name for GPT-4o-mini"
  type        = string
  default     = "gpt-4o-mini"
}

variable "gpt4o_mini_model_version" {
  description = "Model version for GPT-4o-mini"
  type        = string
  default     = "2024-07-18"
}

variable "gpt4o_mini_capacity" {
  description = "Token capacity (TPM in thousands) for GPT-4o-mini deployment"
  type        = number
  default     = 50
}

variable "embedding_deployment_name" {
  description = "Deployment name for text embedding model"
  type        = string
  default     = "text-embedding-3-small"
}

variable "embedding_model_name" {
  description = "Model name for text embedding"
  type        = string
  default     = "text-embedding-3-small"
}

variable "embedding_model_version" {
  description = "Model version for text embedding"
  type        = string
  default     = "1"
}

variable "embedding_capacity" {
  description = "Token capacity (TPM in thousands) for embedding deployment"
  type        = number
  default     = 100
}

# API Management Variables
variable "apim_name" {
  description = "Name of the API Management service"
  type        = string
  default     = "apim-ai-gateway"
}

variable "apim_publisher_name" {
  description = "Publisher name for API Management"
  type        = string
  default     = "Your Organization"
}

variable "apim_publisher_email" {
  description = "Publisher email for API Management"
  type        = string
  default     = "admin@yourdomain.com"
}

variable "apim_sku" {
  description = "SKU for API Management (Format: <tier>_<capacity>, e.g., Developer_1, Premium_1)"
  type        = string
  default     = "Developer_1"

  validation {
    condition     = can(regex("^(Consumption|Developer|Basic|Standard|Premium)_[0-9]+$", var.apim_sku))
    error_message = "apim_sku must be in format: <tier>_<capacity> (e.g., Developer_1, Premium_1)"
  }
}

# API Gateway Policy Variables
variable "rate_limit_calls" {
  description = "Number of API calls allowed per renewal period"
  type        = number
  default     = 100
}

variable "rate_limit_period" {
  description = "Rate limit renewal period in seconds"
  type        = number
  default     = 60
}

variable "token_limit_per_minute" {
  description = "Maximum tokens per minute for Azure OpenAI API"
  type        = number
  default     = 10000
}
