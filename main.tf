terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.16.0, < 5.0.0"
    }
    azapi = {
      source  = "azure/azapi"
      version = "~> 2.0"
    }
  }
}

locals {
  storage_tags_json   = jsonencode(var.tags)
  storage_account_scope = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}/providers/Microsoft.Storage/storageAccounts/${var.storage_account_name}"
  openai_account_scope = "/subscriptions/${var.subscription_id}/resourceGroups/${var.resource_group_name}/providers/Microsoft.CognitiveServices/accounts/${var.openai_account_name}"
  role_assignment_names = {
    hub_queue     = uuidv5("url", "${local.storage_account_scope}|hub|queue")
    project_queue = uuidv5("url", "${local.storage_account_scope}|project|queue")
    apim_openai   = uuidv5("url", "${local.openai_account_scope}|apim|openai-user")
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id

  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

provider "azapi" {
}

# Resource Group
resource "azurerm_resource_group" "ai_gateway" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# Ensure the storage account exists via Azure CLI before Terraform consumes it
data "external" "storage_account_cli" {
  program = [
    "powershell",
    "-NoProfile",
    "-ExecutionPolicy",
    "Bypass",
    "-File",
    "${path.module}/scripts/create-storage-account.ps1",
    "-SubscriptionId",
    var.subscription_id,
    "-ResourceGroupName",
    azurerm_resource_group.ai_gateway.name,
    "-StorageAccountName",
    var.storage_account_name,
    "-Location",
    var.location,
    "-TagsJson",
    local.storage_tags_json,
    "-EmitJson"
  ]

  query = {
    action = "ensure-storage-account"
  }
}

data "azurerm_storage_account" "ai_foundry" {
  name                = var.storage_account_name
  resource_group_name = azurerm_resource_group.ai_gateway.name

  depends_on = [data.external.storage_account_cli]
}

# Microsoft Foundry Hub
resource "azapi_resource" "ai_foundry_hub" {
  type      = "Microsoft.MachineLearningServices/workspaces@2024-10-01"
  name      = var.ai_foundry_hub_name
  location  = azurerm_resource_group.ai_gateway.location
  parent_id = azurerm_resource_group.ai_gateway.id

  identity {
    type = "SystemAssigned"
  }

  body = {
    properties = {
      description   = "Microsoft Foundry Hub for AI Gateway solution"
      friendlyName  = var.ai_foundry_hub_name
      storageAccount = data.azurerm_storage_account.ai_foundry.id
      keyVault       = azurerm_key_vault.ai_foundry.id
      applicationInsights = azurerm_application_insights.ai_foundry.id
      hbiWorkspace   = false
      publicNetworkAccess = var.public_network_access
    }
    kind = "Hub"
  }

  tags = var.tags
}

# Key Vault for Microsoft Foundry
resource "azurerm_key_vault" "ai_foundry" {
  name                       = var.key_vault_name
  resource_group_name        = azurerm_resource_group.ai_gateway.name
  location                   = azurerm_resource_group.ai_gateway.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  purge_protection_enabled   = false
  soft_delete_retention_days = 7

  tags = var.tags
}

# Application Insights for Microsoft Foundry
resource "azurerm_application_insights" "ai_foundry" {
  name                = var.app_insights_name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  location            = azurerm_resource_group.ai_gateway.location
  application_type    = "web"
  workspace_id        = azurerm_log_analytics_workspace.ai_foundry.id

  tags = var.tags
}

# Log Analytics Workspace
resource "azurerm_log_analytics_workspace" "ai_foundry" {
  name                = var.log_analytics_name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  location            = azurerm_resource_group.ai_gateway.location
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = var.tags
}

# Microsoft Foundry Project
resource "azapi_resource" "ai_foundry_project" {
  type      = "Microsoft.MachineLearningServices/workspaces@2024-10-01"
  name      = var.ai_foundry_project_name
  location  = azurerm_resource_group.ai_gateway.location
  parent_id = azurerm_resource_group.ai_gateway.id

  identity {
    type = "SystemAssigned"
  }

  body = {
    properties = {
      description   = "Microsoft Foundry Project for AI applications"
      friendlyName  = var.ai_foundry_project_name
      hubResourceId = azapi_resource.ai_foundry_hub.id
      publicNetworkAccess = var.public_network_access
    }
    kind = "Project"
  }

  tags = var.tags

  depends_on = [azapi_resource.ai_foundry_hub]
}

# Grant Hub managed identity access to Storage Account queues
resource "azurerm_role_assignment" "hub_storage_queue" {
  name                = local.role_assignment_names.hub_queue
  scope                = data.azurerm_storage_account.ai_foundry.id
  role_definition_name = "Storage Queue Data Contributor"
  principal_id         = azapi_resource.ai_foundry_hub.identity[0].principal_id
}

# Grant Project managed identity access to Storage Account queues
resource "azurerm_role_assignment" "project_storage_queue" {
  name                = local.role_assignment_names.project_queue
  scope                = data.azurerm_storage_account.ai_foundry.id
  role_definition_name = "Storage Queue Data Contributor"
  principal_id         = azapi_resource.ai_foundry_project.identity[0].principal_id
}

# Azure OpenAI Service (Connected to Microsoft Foundry)
resource "azurerm_cognitive_account" "openai" {
  name                = var.openai_account_name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  location            = var.openai_location
  kind                = "OpenAI"
  sku_name            = "S0"
  custom_subdomain_name = var.openai_account_name
  local_auth_enabled    = true

  public_network_access_enabled = var.public_network_access == "Enabled" ? true : false

  tags = var.tags
}

# OpenAI Model Deployment - GPT-4o
resource "azurerm_cognitive_deployment" "gpt4o" {
  name                 = var.gpt4o_deployment_name
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = var.gpt4o_model_name
    version = var.gpt4o_model_version
  }

  sku {
    name     = "Standard"
    capacity = var.gpt4o_capacity
  }
}

# OpenAI Model Deployment - GPT-4o-mini
resource "azurerm_cognitive_deployment" "gpt4o_mini" {
  name                 = var.gpt4o_mini_deployment_name
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = var.gpt4o_mini_model_name
    version = var.gpt4o_mini_model_version
  }

  sku {
    name     = "Standard"
    capacity = var.gpt4o_mini_capacity
  }
}

# OpenAI Model Deployment - Text Embedding
resource "azurerm_cognitive_deployment" "embedding" {
  name                 = var.embedding_deployment_name
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = var.embedding_model_name
    version = var.embedding_model_version
  }

  sku {
    name     = "Standard"
    capacity = var.embedding_capacity
  }
}

# API Management Service
resource "azurerm_api_management" "ai_gateway" {
  name                = var.apim_name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  location            = azurerm_resource_group.ai_gateway.location
  publisher_name      = var.apim_publisher_name
  publisher_email     = var.apim_publisher_email
  sku_name            = var.apim_sku

  identity {
    type = "SystemAssigned"
  }

  tags = var.tags
}

# Allow APIM managed identity to call Azure OpenAI with AAD
resource "azurerm_role_assignment" "apim_openai_user" {
  name                = local.role_assignment_names.apim_openai
  scope               = azurerm_cognitive_account.openai.id
  role_definition_name = "Cognitive Services OpenAI User"
  principal_id         = azurerm_api_management.ai_gateway.identity[0].principal_id
}

# Grant APIM access to Key Vault
resource "azurerm_key_vault_access_policy" "apim" {
  key_vault_id = azurerm_key_vault.ai_foundry.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = azurerm_api_management.ai_gateway.identity[0].principal_id

  secret_permissions = [
    "Get",
    "List"
  ]
}

# Store OpenAI API Key in Key Vault
# Note: Temporarily disabled due to provider issue - will be added manually after deployment
# resource "azurerm_key_vault_secret" "openai_key" {
#   name         = "openai-api-key"
#   value        = try(azurerm_cognitive_account.openai.primary_access_key, "placeholder")
#   key_vault_id = azurerm_key_vault.ai_foundry.id
#
#   lifecycle {
#     ignore_changes = [value]
#   }
#
#   depends_on = [
#     azurerm_key_vault_access_policy.current_user,
#     azurerm_key_vault_access_policy.apim,
#     azurerm_cognitive_account.openai
#   ]
# }

# Grant current user access to Key Vault
resource "azurerm_key_vault_access_policy" "current_user" {
  key_vault_id = azurerm_key_vault.ai_foundry.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_client_config.current.object_id

  secret_permissions = [
    "Get",
    "List",
    "Set",
    "Delete",
    "Recover",
    "Backup",
    "Restore",
    "Purge"
  ]
}

# APIM Named Value for OpenAI Endpoint
resource "azurerm_api_management_named_value" "openai_endpoint" {
  name                = "openai-endpoint"
  resource_group_name = azurerm_resource_group.ai_gateway.name
  api_management_name = azurerm_api_management.ai_gateway.name
  display_name        = "openai-endpoint"
  value               = azurerm_cognitive_account.openai.endpoint
}

# APIM Named Value for OpenAI API Key from Key Vault
# Note: Temporarily disabled - will be added manually after deployment
# resource "azurerm_api_management_named_value" "openai_key" {
#   name                = "openai-api-key"
#   resource_group_name = azurerm_resource_group.ai_gateway.name
#   api_management_name = azurerm_api_management.ai_gateway.name
#   display_name        = "openai-api-key"
#   secret              = true
#
#   value_from_key_vault {
#     secret_id = azurerm_key_vault_secret.openai_key.id
#   }
#
#   depends_on = [
#     azurerm_key_vault_access_policy.apim
#   ]
# }

# APIM Backend for Azure OpenAI
resource "azurerm_api_management_backend" "openai" {
  name                = "openai-backend"
  resource_group_name = azurerm_resource_group.ai_gateway.name
  api_management_name = azurerm_api_management.ai_gateway.name
  protocol            = "http"
  url                 = "${trimsuffix(azurerm_cognitive_account.openai.endpoint, "/")}/openai"

  # Rely on APIM managed identity configured in policy for auth

  # depends_on = [
  #   azurerm_api_management_named_value.openai_key
  # ]
}

# APIM API for Azure OpenAI
resource "azurerm_api_management_api" "openai" {
  name                = "azure-openai-api"
  resource_group_name = azurerm_resource_group.ai_gateway.name
  api_management_name = azurerm_api_management.ai_gateway.name
  revision            = "1"
  display_name        = "Azure OpenAI Service API"
  path                = "openai"
  protocols           = ["https"]
  service_url         = "${trimsuffix(azurerm_cognitive_account.openai.endpoint, "/")}/openai"

  subscription_required = true
  subscription_key_parameter_names {
    header = "api-key"
    query  = "subscription-key"
  }
}

# APIM API Operation - Chat Completions
resource "azurerm_api_management_api_operation" "chat_completions" {
  operation_id        = "chat-completions"
  api_name            = azurerm_api_management_api.openai.name
  api_management_name = azurerm_api_management.ai_gateway.name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  display_name        = "Creates a completion for the chat message"
  method              = "POST"
  url_template        = "/deployments/{deployment-id}/chat/completions"

  template_parameter {
    name     = "deployment-id"
    required = true
    type     = "string"
  }

  request {
    query_parameter {
      name     = "api-version"
      required = true
      type     = "string"
    }
  }

  response {
    status_code = 200
  }
}

# APIM API Operation - Embeddings
resource "azurerm_api_management_api_operation" "embeddings" {
  operation_id        = "embeddings"
  api_name            = azurerm_api_management_api.openai.name
  api_management_name = azurerm_api_management.ai_gateway.name
  resource_group_name = azurerm_resource_group.ai_gateway.name
  display_name        = "Get embeddings for text"
  method              = "POST"
  url_template        = "/deployments/{deployment-id}/embeddings"

  template_parameter {
    name     = "deployment-id"
    required = true
    type     = "string"
  }

  request {
    query_parameter {
      name     = "api-version"
      required = true
      type     = "string"
    }
  }

  response {
    status_code = 200
  }
}

# APIM Policy - Rate Limiting and Token Limiting
resource "azurerm_api_management_api_policy" "openai_policy" {
  api_name            = azurerm_api_management_api.openai.name
  api_management_name = azurerm_api_management.ai_gateway.name
  resource_group_name = azurerm_resource_group.ai_gateway.name

  xml_content = <<XML
<policies>
  <inbound>
    <base />
    <set-backend-service backend-id="openai-backend" />
    <authentication-managed-identity resource="https://cognitiveservices.azure.com" />
    <rate-limit-by-key calls="${var.rate_limit_calls}" renewal-period="${var.rate_limit_period}" counter-key="@(context.Subscription?.Id ?? "anonymous")" />
    <azure-openai-token-limit tokens-per-minute="${var.token_limit_per_minute}" counter-key="@(context.Subscription?.Id ?? "anonymous")" estimate-prompt-tokens="true" />
    <cors allow-credentials="false">
      <allowed-origins>
        <origin>*</origin>
      </allowed-origins>
      <allowed-methods>
        <method>GET</method>
        <method>POST</method>
      </allowed-methods>
      <allowed-headers>
        <header>*</header>
      </allowed-headers>
    </cors>
  </inbound>
  <backend>
    <base />
  </backend>
  <outbound>
    <base />
    <set-header name="X-Content-Type-Options" exists-action="override">
      <value>nosniff</value>
    </set-header>
    <set-header name="X-Frame-Options" exists-action="override">
      <value>DENY</value>
    </set-header>
  </outbound>
  <on-error>
    <base />
  </on-error>
</policies>
XML

  depends_on = [
    azurerm_api_management_backend.openai
    # azurerm_api_management_named_value.openai_key
  ]
}

# APIM Product for AI Gateway
resource "azurerm_api_management_product" "ai_gateway" {
  product_id            = "ai-gateway-product"
  api_management_name   = azurerm_api_management.ai_gateway.name
  resource_group_name   = azurerm_resource_group.ai_gateway.name
  display_name          = "AI Gateway Product"
  description           = "Product for accessing AI services through the gateway"
  subscription_required = true
  approval_required     = false
  published             = true
}

# Associate API with Product
resource "azurerm_api_management_product_api" "openai" {
  api_name            = azurerm_api_management_api.openai.name
  product_id          = azurerm_api_management_product.ai_gateway.product_id
  api_management_name = azurerm_api_management.ai_gateway.name
  resource_group_name = azurerm_resource_group.ai_gateway.name
}

# APIM Diagnostic Settings
resource "azurerm_api_management_api_diagnostic" "openai" {
  identifier               = "applicationinsights"
  resource_group_name      = azurerm_resource_group.ai_gateway.name
  api_management_name      = azurerm_api_management.ai_gateway.name
  api_name                 = azurerm_api_management_api.openai.name
  api_management_logger_id = azurerm_api_management_logger.app_insights.id

  sampling_percentage       = 100.0
  always_log_errors         = true
  log_client_ip             = true
  verbosity                 = "information"
  http_correlation_protocol = "W3C"

  frontend_request {
    body_bytes     = 1024
    headers_to_log = ["content-type", "accept", "origin"]
  }

  frontend_response {
    body_bytes     = 1024
    headers_to_log = ["content-type", "content-length"]
  }

  backend_request {
    body_bytes     = 1024
    headers_to_log = ["content-type"]
  }

  backend_response {
    body_bytes     = 1024
    headers_to_log = ["content-type", "content-length"]
  }
}

# APIM Logger for Application Insights
resource "azurerm_api_management_logger" "app_insights" {
  name                = "app-insights-logger"
  api_management_name = azurerm_api_management.ai_gateway.name
  resource_group_name = azurerm_resource_group.ai_gateway.name

  application_insights {
    instrumentation_key = azurerm_application_insights.ai_foundry.instrumentation_key
  }
}

# Data sources
data "azurerm_client_config" "current" {}
