# Azure AI Gateway with API Management and Microsoft Foundry

This Terraform configuration deploys a complete Azure AI Gateway solution with Azure API Management (APIM) and Microsoft Foundry.

## Architecture Overview

This solution deploys:

- **Microsoft Foundry Hub & Project**: Central workspace for AI development
- **Azure OpenAI Service**: With GPT-4o, GPT-4o-mini, and text-embedding-3-small models
- **Azure API Management**: AI Gateway with rate limiting, token management, and monitoring
- **Azure Key Vault**: Secure storage for API keys and secrets
- **Azure Application Insights**: Monitoring and analytics
- **Azure Storage Account**: Supporting storage for Microsoft Foundry
- **Log Analytics Workspace**: Centralized logging

## Features

### API Management as AI Gateway
- ✅ Rate limiting per subscription
- ✅ Token-based limiting for Azure OpenAI
- ✅ API key management via Key Vault
- ✅ CORS configuration
- ✅ Request/response logging
- ✅ Subscription-based access control
- ✅ Comprehensive monitoring

### Microsoft Foundry
- ✅ Microsoft Foundry Hub for centralized management
- ✅ Microsoft Foundry Project for application development
- ✅ Integrated with Azure OpenAI
- ✅ Built-in observability

### Security
- ✅ Managed Identity for APIM
- ✅ Key Vault integration
- ✅ Secure API key storage
- ✅ Network access controls

## Prerequisites

1. **Azure Subscription** with permissions to create resources
2. **Terraform** >= 1.0 installed ([Installation Guide](https://developer.hashicorp.com/terraform/install))
   ```powershell
   # Install Terraform on Windows using winget
   winget install Hashicorp.Terraform
   ```
3. **Azure CLI** installed and authenticated
   ```powershell
   # Install Azure CLI
   winget install Microsoft.AzureCLI
   
   # Login to Azure
   az login
   
   # Set your subscription
   az account set --subscription "YOUR_SUBSCRIPTION_ID"
   ```

## Quick Start

### 1. Clone or Download this Repository

```powershell
cd c:\Users\pramoddahale\source\repos\AI-Gateway
```

### 2. Configure Variables

Copy the example variables file and customize it:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your preferred values:
- Update resource names (must be globally unique for Storage, Key Vault, OpenAI, APIM)
- Set your publisher name and email for APIM
- Adjust model capacities and rate limits
- Configure tags for your organization

> **Note**
> The storage account is provisioned through the Azure CLI (not the azurerm provider) to satisfy policies that disallow shared-key authentication. Terraform automatically runs `scripts/create-storage-account.ps1` during apply/plan, so make sure the Azure CLI is installed and logged in.

### 3. Initialize Terraform

```powershell
terraform init
```

This downloads the required providers (azurerm and azapi).

### 4. Validate Configuration

```powershell
terraform validate
```

### 5. Preview Changes

```powershell
terraform plan
```

Review the resources that will be created.

### 6. Deploy Infrastructure

```powershell
terraform apply -auto-approve
```

This will create all resources. Deployment typically takes 15-20 minutes.

### 7. Retrieve Outputs

After successful deployment:

```powershell
# View all outputs
terraform output

# View specific outputs
terraform output apim_gateway_url
terraform output openai_api_path
terraform output ai_foundry_portal_url

# View sensitive outputs
terraform output -raw openai_primary_key
terraform output -raw application_insights_instrumentation_key
```

## Using the AI Gateway

### Get API Management Subscription Key

1. Navigate to the APIM Developer Portal (URL from `apim_developer_portal_url` output)
2. Sign up or sign in
3. Subscribe to the "AI Gateway Product"
4. Copy your subscription key

### Test Chat Completions API

```powershell
# PowerShell example with Invoke-RestMethod
$apimUrl = terraform output -raw apim_gateway_url
$deploymentName = terraform output -raw gpt4o_deployment_name
$subscriptionKey = $env:YOUR_SUBSCRIPTION_KEY
if (-not $subscriptionKey) { $subscriptionKey = "YOUR_SUBSCRIPTION_KEY" }

$headers = @{
    "Content-Type" = "application/json"
    "api-key"      = $subscriptionKey
}

$body = @'
{
  "messages": [
    { "role": "system", "content": "You are a helpful assistant." },
    { "role": "user",   "content": "What is Azure AI?" }
  ],
  "max_tokens": 150
}
'@

Invoke-RestMethod -Method Post `
    -Uri "$apimUrl/openai/deployments/$deploymentName/chat/completions?api-version=2024-02-01" `
    -Headers $headers `
    -Body $body
```

### Test Embeddings API

```powershell
$embeddingDeployment = terraform output -raw embedding_deployment_name

$embeddingBody = @{
    input = "Azure AI is amazing"
} | ConvertTo-Json

Invoke-RestMethod -Method Post `
    -Uri "$apimUrl/openai/deployments/$embeddingDeployment/embeddings?api-version=2024-02-01" `
    -Headers $headers `
    -Body $embeddingBody
```

## Access Microsoft Foundry Portal

1. Get the Microsoft Foundry Portal URL:
   ```powershell
   terraform output ai_foundry_portal_url
   # Opens: https://ai.azure.com
   ```

## Storage Account Provisioning Script

Azure policies in this environment forbid shared-key authentication, so the storage account is created and configured outside the azurerm provider. Terraform triggers `scripts/create-storage-account.ps1` through an `external` data source before it references the account (Windows PowerShell is used by default). You can also run the script manually whenever you need to update tags or re-create the account:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\create-storage-account.ps1 `
    -SubscriptionId "<your-subscription-id>" `
    -ResourceGroupName "<resource-group-name>" `
    -StorageAccountName "<storage-account-name>" `
    -Location "<region>" `
    -TagsJson '{"Environment":"Production","Project":"AI-Gateway","ManagedBy":"Terraform"}'
```

When executed by Terraform, the script automatically:

- Ensures the storage account exists (creating it if necessary)
- Sets TLS 1.2, HTTPS-only access, and disables shared-key authentication
- Applies the same tag set defined in `terraform.tfvars`

2. Navigate to your project in the portal
3. Explore deployments, playground, and monitoring features

## Monitoring and Observability

### Application Insights

- View API usage, performance, and errors
- Access via Azure Portal (link in `azure_portal_links` output)
- Query logs and set up alerts

### API Management Analytics

- View API calls, latency, and errors
- Access via APIM Azure Portal page
- Monitor rate limiting and token usage

## Configuration

### Adjust Rate Limits

Edit `terraform.tfvars`:

```hcl
rate_limit_calls      = 200    # Calls per renewal period
rate_limit_period     = 60     # Period in seconds
token_limit_per_minute = 20000 # Tokens per minute
```

Then reapply:

```powershell
terraform apply -auto-approve
```

### Add More Model Deployments

Edit `main.tf` to add additional model deployments (e.g., GPT-4 Turbo, DALL-E):

```hcl
resource "azurerm_cognitive_deployment" "gpt4_turbo" {
  name                 = "gpt-4-turbo"
  cognitive_account_id = azurerm_cognitive_account.openai.id

  model {
    format  = "OpenAI"
    name    = "gpt-4"
    version = "turbo-2024-04-09"
  }

  sku {
    name     = "Standard"
    capacity = 30
  }
}
```

### Change APIM SKU

Edit `terraform.tfvars`:

```hcl
apim_sku = "Standard_1"  # Or Premium_1 for enterprise features
```

Note: Changing SKU may cause downtime. Plan accordingly.

## Cost Considerations

- **API Management**: Developer tier ~$50/month, Standard ~$700/month, Premium ~$3,000/month
- **Azure OpenAI**: Pay-per-token usage (varies by model)
- **AI Foundry**: No direct cost (uses underlying service costs)
- **Storage, Key Vault, App Insights**: Minimal costs based on usage

Use Azure Cost Management to monitor spending.

## Security Best Practices

1. **Enable Private Endpoints** (for production):
   - Configure VNet integration for APIM
   - Use private endpoints for OpenAI and Key Vault

2. **Restrict Public Access**:
   ```hcl
   public_network_access = "Disabled"
   ```

3. **Rotate API Keys Regularly**:
   - Use Key Vault key rotation policies
   - Update APIM named values

4. **Enable APIM Policies**:
   - Add IP filtering
   - Implement OAuth/JWT validation
   - Add request validation

5. **Monitor and Alert**:
   - Set up Azure Monitor alerts
   - Configure Application Insights alerts
   - Review APIM logs regularly

## Troubleshooting

### Deployment Failures

**Issue**: "Name already exists" error

**Solution**: Update resource names in `terraform.tfvars` to be globally unique.

**Issue**: "Quota exceeded" for Azure OpenAI

**Solution**: Request quota increase in Azure Portal or reduce model capacity.

**Issue**: "InvalidTemplateDeployment" for Microsoft Foundry

**Solution**: Ensure the region supports Microsoft Foundry. Try `eastus`, `westus`, or `westeurope`.

### API Access Issues

**Issue**: 401 Unauthorized when calling APIM

**Solution**: 
- Verify subscription key is correct
- Check if subscription is active in APIM Developer Portal
- Ensure product is published

**Issue**: 429 Rate Limit Exceeded

**Solution**:
- Increase rate limits in `terraform.tfvars`
- Implement retry logic in your application
- Consider upgrading APIM tier

**Issue**: 500 Internal Server Error

**Solution**:
- Check APIM backend health
- Verify OpenAI service is running
- Check Key Vault access policies
- Review Application Insights logs

## Clean Up

To destroy all resources:

```powershell
terraform destroy -auto-approve
```

**Warning**: This will permanently delete all resources including data stored in the storage account.

## File Structure

```
AI-Gateway/
├── main.tf                      # Main Terraform configuration
├── variables.tf                 # Variable definitions
├── outputs.tf                   # Output definitions
├── terraform.tfvars.example     # Example variables file
├── terraform.tfvars             # Your actual variables (gitignored)
├── scripts/                     # Helper automation scripts
│   └── create-storage-account.ps1
└── README.md                    # This file
```

## Additional Resources

- [Azure API Management Documentation](https://learn.microsoft.com/azure/api-management/)
- [Microsoft Foundry Documentation](https://learn.microsoft.com/azure/ai-foundry/)
- [Azure OpenAI Service Documentation](https://learn.microsoft.com/azure/ai-services/openai/)
- [Terraform Azure Provider Documentation](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)

## Support

For issues or questions:
1. Check the [Troubleshooting](#troubleshooting) section
2. Review Azure service health in Azure Portal
3. Check Terraform and Azure CLI versions
4. Review Application Insights logs

## License

This Terraform configuration is provided as-is for use with Azure services.
