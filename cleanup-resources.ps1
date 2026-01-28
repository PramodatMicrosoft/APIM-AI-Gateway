# Cleanup Script for Failed Terraform Deployment
# Run this script to clean up partially deployed resources before retrying

Write-Host "=== Azure Resource Cleanup Script ===" -ForegroundColor Cyan
Write-Host ""

$subscriptionId = "f485d17c-35a7-43f5-a315-04f989850143"
$resourceGroup = "rg-ai-gateway-prod"

# Set subscription
Write-Host "Setting subscription..." -ForegroundColor Yellow
az account set --subscription $subscriptionId

Write-Host ""
Write-Host "=== Checking for resources to clean up ===" -ForegroundColor Cyan
Write-Host ""

# Check for deleted Key Vault
Write-Host "1. Checking for soft-deleted Key Vaults..." -ForegroundColor Yellow
$deletedKvs = az keyvault list-deleted --query "[?name=='kv-ai-foundry-prod']" -o json | ConvertFrom-Json
if ($deletedKvs.Count -gt 0) {
    Write-Host "   Found soft-deleted Key Vault: kv-ai-foundry-prod" -ForegroundColor Red
    Write-Host "   Purging..." -ForegroundColor Yellow
    az keyvault purge --name "kv-ai-foundry-prod" --no-wait
    Write-Host "   ✓ Purge initiated (will complete in background)" -ForegroundColor Green
} else {
    Write-Host "   ✓ No soft-deleted Key Vaults found" -ForegroundColor Green
}

Write-Host ""

# Check for existing APIM
Write-Host "2. Checking for existing APIM services..." -ForegroundColor Yellow
$apim = az apim list --query "[?name=='apim-ai-gateway-prod']" -o json | ConvertFrom-Json
if ($apim.Count -gt 0) {
    Write-Host "   Found APIM: apim-ai-gateway-prod" -ForegroundColor Red
    Write-Host "   Location: $($apim[0].location)" -ForegroundColor White
    Write-Host "   Resource Group: $($apim[0].resourceGroup)" -ForegroundColor White
    Write-Host ""
    $response = Read-Host "   Delete this APIM service? (yes/no)"
    if ($response -eq "yes") {
        Write-Host "   Deleting APIM (this takes 5-10 minutes)..." -ForegroundColor Yellow
        az apim delete --name "apim-ai-gateway-prod" --resource-group $apim[0].resourceGroup --yes --no-wait
        Write-Host "   ✓ Deletion initiated (will complete in background)" -ForegroundColor Green
    }
} else {
    Write-Host "   ✓ No existing APIM services found" -ForegroundColor Green
}

Write-Host ""

# Check for existing Key Vault
Write-Host "3. Checking for active Key Vaults..." -ForegroundColor Yellow
$kv = az keyvault list --query "[?name=='kv-ai-foundry-prod']" -o json | ConvertFrom-Json
if ($kv.Count -gt 0) {
    Write-Host "   Found active Key Vault: kv-ai-foundry-prod" -ForegroundColor Red
    Write-Host "   Location: $($kv[0].location)" -ForegroundColor White
    Write-Host "   Resource Group: $($kv[0].resourceGroup)" -ForegroundColor White
    Write-Host ""
    $response = Read-Host "   Delete this Key Vault? (yes/no)"
    if ($response -eq "yes") {
        Write-Host "   Deleting Key Vault..." -ForegroundColor Yellow
        az keyvault delete --name "kv-ai-foundry-prod" --resource-group $kv[0].resourceGroup
        Write-Host "   Purging Key Vault..." -ForegroundColor Yellow
        az keyvault purge --name "kv-ai-foundry-prod"
        Write-Host "   ✓ Key Vault deleted and purged" -ForegroundColor Green
    }
} else {
    Write-Host "   ✓ No active Key Vaults found" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== Cleanup Summary ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "To retry deployment:" -ForegroundColor Yellow
Write-Host "1. Wait 5-10 minutes for background deletions to complete" -ForegroundColor White
Write-Host "2. Run: terraform destroy -auto-approve" -ForegroundColor White
Write-Host "3. Update resource names in terraform.tfvars to ensure uniqueness" -ForegroundColor White
Write-Host "4. Run: terraform plan" -ForegroundColor White
Write-Host "5. Run: terraform apply" -ForegroundColor White
Write-Host ""
