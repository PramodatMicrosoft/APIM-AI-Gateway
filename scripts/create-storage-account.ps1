param(
    [Parameter(Mandatory = $true)]
    [string]$SubscriptionId,

    [Parameter(Mandatory = $true)]
    [string]$ResourceGroupName,

    [Parameter(Mandatory = $true)]
    [string]$StorageAccountName,

    [Parameter(Mandatory = $true)]
    [string]$Location,

    [string]$TagsJson = "{}",

    [switch]$EmitJson = $false
)

$ErrorActionPreference = "Stop"

function Write-Status {
    param([string]$Message)

    if (-not $EmitJson) {
        Write-Host $Message
    }
}

function ConvertTo-HashtableFromJson {
    param([string]$Json)

    if ([string]::IsNullOrWhiteSpace($Json)) {
        return @{}
    }

    $converted = ConvertFrom-Json -InputObject $Json
    if ($converted -is [System.Collections.IDictionary]) {
        return $converted
    }

    $result = @{}
    foreach ($property in $converted.PSObject.Properties) {
        $result[$property.Name] = [string]$property.Value
    }

    return $result
}

function Get-TagArguments {
    param([hashtable]$Tags)

    if (-not $Tags -or $Tags.Keys.Count -eq 0) {
        return @()
    }

    $args = @()
    foreach ($key in $Tags.Keys) {
        $args += ("{0}={1}" -f $key, $Tags[$key])
    }

    return $args
}

function Ensure-ResourceGroup {
    param(
        [string]$Name,
        [string]$Location,
        [string[]]$TagsArguments
    )

    $group = $null
    try {
        $raw = az group show --name $Name --output json --only-show-errors
        if ($raw) {
            $group = $raw | ConvertFrom-Json
        }
    }
    catch {
        $group = $null
    }

    if (-not $group) {
        Write-Status "Creating resource group '$Name'"
        $args = @("group", "create", "--name", $Name, "--location", $Location)
        if ($TagsArguments.Count -gt 0) {
            $args += "--tags"
            $args += $TagsArguments
        }

        az @args --only-show-errors | Out-Null
    }
}

if ($SubscriptionId) {
    Write-Status "Switching to subscription: $SubscriptionId"
    az account set --subscription $SubscriptionId | Out-Null
}

$tagsTable = ConvertTo-HashtableFromJson -Json $TagsJson
$tagArgs = Get-TagArguments -Tags $tagsTable

Ensure-ResourceGroup -Name $ResourceGroupName -Location $Location -TagsArguments $tagArgs

function Ensure-StorageAccount {
    param(
        [string]$Rg,
        [string]$Name,
        [string]$Location,
        [string[]]$TagsArguments
    )

    $existing = $null
    try {
        $raw = az storage account show `
            --name $Name `
            --resource-group $Rg `
            --only-show-errors `
            --output json
        if ($raw) {
            $existing = $raw | ConvertFrom-Json
        }
    }
    catch {
        $existing = $null
    }

    if (-not $existing) {
        Write-Status "Creating storage account '$Name' in resource group '$Rg'"
        $createArgs = @(
            "storage", "account", "create",
            "--name", $Name,
            "--resource-group", $Rg,
            "--location", $Location,
            "--sku", "Standard_LRS",
            "--kind", "StorageV2",
            "--allow-blob-public-access", "false",
            "--min-tls-version", "TLS1_2",
            "--https-only", "true",
            "--allow-shared-key-access", "false"
        )

        if ($TagsArguments.Count -gt 0) {
            $createArgs += "--tags"
            $createArgs += $TagsArguments
        }

        az @createArgs --only-show-errors | Out-Null
    }
    else {
        Write-Status "Storage account '$Name' already exists. Verifying configuration..."
    }

    $updateArgs = @(
        "storage", "account", "update",
        "--name", $Name,
        "--resource-group", $Rg,
        "--allow-shared-key-access", "false"
    )

    if ($TagsArguments.Count -gt 0) {
        $updateArgs += "--tags"
        $updateArgs += $TagsArguments
    }

    az @updateArgs --only-show-errors | Out-Null
}

Ensure-StorageAccount -Rg $ResourceGroupName -Name $StorageAccountName -Location $Location -TagsArguments $tagArgs

if ($EmitJson) {
    @{ status = "ready"; storageAccount = $StorageAccountName } | ConvertTo-Json -Compress
}
else {
    Write-Host "Storage account '$StorageAccountName' is ready for Terraform."
}
