output "resource_group_name" {
  description = "Name of the resource group"
  value       = azurerm_resource_group.ai_gateway.name
}

output "resource_group_location" {
  description = "Location of the resource group"
  value       = azurerm_resource_group.ai_gateway.location
}

# Microsoft Foundry Outputs
output "ai_foundry_hub_id" {
  description = "ID of the Microsoft Foundry Hub"
  value       = azapi_resource.ai_foundry_hub.id
}

output "ai_foundry_hub_name" {
  description = "Name of the Microsoft Foundry Hub"
  value       = azapi_resource.ai_foundry_hub.name
}

output "ai_foundry_project_id" {
  description = "ID of the Microsoft Foundry Project"
  value       = azapi_resource.ai_foundry_project.id
}

output "ai_foundry_project_name" {
  description = "Name of the Microsoft Foundry Project"
  value       = azapi_resource.ai_foundry_project.name
}

output "ai_foundry_portal_url" {
  description = "URL to access Microsoft Foundry Portal"
  value       = "https://ai.azure.com"
}

# Azure OpenAI Outputs
output "openai_endpoint" {
  description = "Endpoint URL for Azure OpenAI service"
  value       = azurerm_cognitive_account.openai.endpoint
}

output "openai_account_name" {
  description = "Name of the Azure OpenAI account"
  value       = azurerm_cognitive_account.openai.name
}

output "openai_primary_key" {
  description = "Primary API key for Azure OpenAI (Sensitive)"
  value       = azurerm_cognitive_account.openai.primary_access_key
  sensitive   = true
}

output "gpt4o_deployment_name" {
  description = "Deployment name for GPT-4o model"
  value       = azurerm_cognitive_deployment.gpt4o.name
}

output "gpt4o_mini_deployment_name" {
  description = "Deployment name for GPT-4o-mini model"
  value       = azurerm_cognitive_deployment.gpt4o_mini.name
}

output "embedding_deployment_name" {
  description = "Deployment name for text embedding model"
  value       = azurerm_cognitive_deployment.embedding.name
}

# API Management Outputs
output "apim_name" {
  description = "Name of the API Management service"
  value       = azurerm_api_management.ai_gateway.name
}

output "apim_gateway_url" {
  description = "Gateway URL for API Management"
  value       = azurerm_api_management.ai_gateway.gateway_url
}

output "apim_developer_portal_url" {
  description = "Developer Portal URL for API Management"
  value       = azurerm_api_management.ai_gateway.developer_portal_url
}

output "apim_management_api_url" {
  description = "Management API URL for API Management"
  value       = azurerm_api_management.ai_gateway.management_api_url
}

output "apim_principal_id" {
  description = "Principal ID of the API Management managed identity"
  value       = azurerm_api_management.ai_gateway.identity[0].principal_id
}

output "openai_api_path" {
  description = "API path for Azure OpenAI in APIM"
  value       = "${azurerm_api_management.ai_gateway.gateway_url}/${azurerm_api_management_api.openai.path}"
}

output "apim_product_id" {
  description = "Product ID for AI Gateway"
  value       = azurerm_api_management_product.ai_gateway.product_id
}

# Storage and Monitoring Outputs
output "storage_account_name" {
  description = "Name of the storage account"
  value       = data.azurerm_storage_account.ai_foundry.name
}

output "key_vault_name" {
  description = "Name of the Key Vault"
  value       = azurerm_key_vault.ai_foundry.name
}

output "key_vault_uri" {
  description = "URI of the Key Vault"
  value       = azurerm_key_vault.ai_foundry.vault_uri
}

output "application_insights_name" {
  description = "Name of Application Insights"
  value       = azurerm_application_insights.ai_foundry.name
}

output "application_insights_instrumentation_key" {
  description = "Instrumentation key for Application Insights (Sensitive)"
  value       = azurerm_application_insights.ai_foundry.instrumentation_key
  sensitive   = true
}

output "application_insights_connection_string" {
  description = "Connection string for Application Insights (Sensitive)"
  value       = azurerm_application_insights.ai_foundry.connection_string
  sensitive   = true
}

output "log_analytics_workspace_id" {
  description = "ID of the Log Analytics Workspace"
  value       = azurerm_log_analytics_workspace.ai_foundry.id
}

# Quick Start Commands
output "quick_start_commands" {
  description = "Quick start commands for using the AI Gateway"
  value = <<-EOT
    # Test the AI Gateway with PowerShell Invoke-RestMethod:
    
    # 1. Get an API Management subscription key from Azure Portal:
    #    Go to: ${azurerm_api_management.ai_gateway.developer_portal_url}
    
    # 2. Prepare headers and request body:
    $headers = @{
      "Content-Type" = "application/json"
      "api-key"      = "YOUR_SUBSCRIPTION_KEY"
    }
    
    $body = @'
    {
      "messages": [
        { "role": "system", "content": "You are a helpful assistant." },
        { "role": "user",   "content": "Hello, how are you?" }
      ],
      "max_tokens": 100
    }
    '@
    
    Invoke-RestMethod -Method Post `
      -Uri "${azurerm_api_management.ai_gateway.gateway_url}/${azurerm_api_management_api.openai.path}/deployments/${azurerm_cognitive_deployment.gpt4o.name}/chat/completions?api-version=2024-02-01" `
      -Headers $headers `
      -Body $body
    
    # 3. View Microsoft Foundry Portal:
    #    Open: https://ai.azure.com
    #    Navigate to your project: ${azapi_resource.ai_foundry_project.name}
    
    # 4. Monitor API usage in Application Insights:
    #    Go to Azure Portal -> ${azurerm_application_insights.ai_foundry.name}
  EOT
}

# Azure Portal Links
output "azure_portal_links" {
  description = "Direct links to Azure Portal resources"
  value = {
    resource_group    = "https://portal.azure.com/#@/resource${azurerm_resource_group.ai_gateway.id}"
    apim              = "https://portal.azure.com/#@/resource${azurerm_api_management.ai_gateway.id}"
    openai            = "https://portal.azure.com/#@/resource${azurerm_cognitive_account.openai.id}"
    ai_foundry_hub    = "https://portal.azure.com/#@/resource${azapi_resource.ai_foundry_hub.id}"
    ai_foundry_project = "https://portal.azure.com/#@/resource${azapi_resource.ai_foundry_project.id}"
    key_vault         = "https://portal.azure.com/#@/resource${azurerm_key_vault.ai_foundry.id}"
    app_insights      = "https://portal.azure.com/#@/resource${azurerm_application_insights.ai_foundry.id}"
  }
}
