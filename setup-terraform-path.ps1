# Terraform PATH Setup Script
# This script ensures Terraform is accessible in your PowerShell session

Write-Host "=== Terraform PATH Setup ===" -ForegroundColor Cyan
Write-Host ""

# Terraform installation path (WinGet installation)
$terraformPath = "C:\Users\pramoddahale\AppData\Local\Microsoft\WinGet\Packages\Hashicorp.Terraform_Microsoft.Winget.Source_8wekyb3d8bbwe"

# Check if Terraform exists at this path
if (Test-Path "$terraformPath\terraform.exe") {
    Write-Host "✓ Terraform found at: $terraformPath" -ForegroundColor Green
    
    # Check if already in User PATH (permanent)
    $userPath = [Environment]::GetEnvironmentVariable("Path", "User")
    if ($userPath -notlike "*$terraformPath*") {
        Write-Host "⚠ Adding Terraform to User PATH (permanent)..." -ForegroundColor Yellow
        [Environment]::SetEnvironmentVariable("Path", "$userPath;$terraformPath", "User")
        Write-Host "✓ Terraform added to User PATH" -ForegroundColor Green
    } else {
        Write-Host "✓ Terraform already in User PATH" -ForegroundColor Green
    }
    
    # Refresh current session PATH
    Write-Host "⚠ Refreshing current session PATH..." -ForegroundColor Yellow
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
    Write-Host "✓ Session PATH refreshed" -ForegroundColor Green
    
    # Verify Terraform is accessible
    Write-Host ""
    Write-Host "Verifying Terraform installation..." -ForegroundColor Cyan
    try {
        $version = terraform version
        Write-Host "✓ $version" -ForegroundColor Green
        Write-Host ""
        Write-Host "=== Terraform is ready to use! ===" -ForegroundColor Green
        Write-Host ""
        Write-Host "You can now run Terraform commands:" -ForegroundColor Cyan
        Write-Host "  terraform init" -ForegroundColor White
        Write-Host "  terraform validate" -ForegroundColor White
        Write-Host "  terraform plan" -ForegroundColor White
        Write-Host "  terraform apply" -ForegroundColor White
    } catch {
        Write-Host "✗ Error: Terraform is not accessible. Please restart PowerShell." -ForegroundColor Red
        Write-Host "  After restarting, Terraform will be available automatically." -ForegroundColor Yellow
    }
} else {
    Write-Host "✗ Terraform not found at expected location" -ForegroundColor Red
    Write-Host ""
    Write-Host "Please install Terraform using:" -ForegroundColor Yellow
    Write-Host "  winget install Hashicorp.Terraform" -ForegroundColor White
}
