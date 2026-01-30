# VM SKU Availability Checker for Azure Deployment
# This script checks VM SKU availability and quota in specified regions

param(
    [Parameter(Mandatory=$false)]
    [string[]]$Regions = @('swedencentral', 'uksouth', 'ukwest'),
    
    [Parameter(Mandatory=$false)]
    [string]$PreferredSku = 'Standard_B2s',
    
    [Parameter(Mandatory=$false)]
    [string[]]$AlternativeSkus = @('Standard_B1s', 'Standard_B2ms', 'Standard_D2s_v3', 'Standard_DS1_v2')
)

Write-Host "`n🔍 Azure VM SKU Availability Checker`n" -ForegroundColor Cyan

# Function to check SKU availability in a region
function Get-SkuAvailability {
    param(
        [string]$Region,
        [string]$SkuName
    )
    
    $skuInfo = az vm list-skus --location $Region --size $SkuName --query "[?name=='$SkuName']" 2>$null | ConvertFrom-Json
    
    if ($skuInfo) {
        $restrictions = $skuInfo[0].restrictions
        if ($restrictions -and $restrictions.Count -gt 0) {
            return @{
                Available = $false
                Reason = $restrictions[0].reasonCode
                Message = "Restricted: $($restrictions[0].reasonCode)"
            }
        }
        return @{
            Available = $true
            Reason = "Available"
            Message = "✅ Available"
        }
    }
    else {
        return @{
            Available = $false
            Reason = "NotFound"
            Message = "❌ SKU not found in region"
        }
    }
}

# Function to check quota for a SKU family
function Get-QuotaInfo {
    param(
        [string]$Region,
        [string]$SkuName
    )
    
    # Extract family from SKU name (e.g., Standard_B2s -> standardBSFamily)
    $family = switch -Regex ($SkuName) {
        'Standard_B'  { 'standardBSFamily' }
        'Standard_D'  { 'standardDSv3Family' }
        'Standard_DS' { 'standardDSv2Family' }
        'Standard_E'  { 'standardESv3Family' }
        default { 'standardBSFamily' }
    }
    
    $usage = az vm list-usage --location $Region --query "[?localName=='$family']" 2>$null | ConvertFrom-Json
    
    if ($usage -and $usage.Count -gt 0) {
        $current = $usage[0].currentValue
        $limit = $usage[0].limit
        $available = $limit - $current
        
        return @{
            Current = $current
            Limit = $limit
            Available = $available
            Family = $family
            Percentage = [math]::Round(($current / $limit) * 100, 1)
        }
    }
    else {
        return @{
            Current = 0
            Limit = 0
            Available = 0
            Family = $family
            Percentage = 0
        }
    }
}

# Check preferred SKU across all regions
Write-Host "Checking preferred SKU: $PreferredSku`n" -ForegroundColor Yellow

$results = @()

foreach ($region in $Regions) {
    Write-Host "Region: $region" -ForegroundColor Cyan
    
    # Check SKU availability
    $availability = Get-SkuAvailability -Region $region -SkuName $PreferredSku
    
    # Check quota
    $quota = Get-QuotaInfo -Region $region -SkuName $PreferredSku
    
    $result = [PSCustomObject]@{
        Region = $region
        SKU = $PreferredSku
        Available = $availability.Available
        Status = $availability.Message
        QuotaUsed = $quota.Current
        QuotaLimit = $quota.Limit
        QuotaAvailable = $quota.Available
        QuotaPercentage = "$($quota.Percentage)%"
        Recommended = $availability.Available -and $quota.Available -gt 0
    }
    
    $results += $result
    
    # Display results
    Write-Host "  Availability: $($availability.Message)" -ForegroundColor $(if ($availability.Available) {'Green'} else {'Red'})
    Write-Host "  Quota: $($quota.Current)/$($quota.Limit) cores used ($($quota.Percentage)%)" -ForegroundColor $(if ($quota.Available -gt 0) {'Green'} else {'Red'})
    Write-Host "  Available cores: $($quota.Available)" -ForegroundColor $(if ($quota.Available -gt 0) {'Green'} else {'Yellow'})
    Write-Host ""
}

# Display summary table
Write-Host "`n📊 Summary Table:`n" -ForegroundColor Cyan
$results | Format-Table -AutoSize

# Find best region for deployment
$bestRegion = $results | Where-Object { $_.Recommended -eq $true } | Select-Object -First 1

if ($bestRegion) {
    Write-Host "✅ Recommended Region: $($bestRegion.Region)" -ForegroundColor Green
    Write-Host "   SKU $PreferredSku is available with $($bestRegion.QuotaAvailable) cores available`n" -ForegroundColor White
}
else {
    Write-Host "⚠️ $PreferredSku is not available in any specified region!`n" -ForegroundColor Yellow
    Write-Host "🔄 Checking alternative SKUs...`n" -ForegroundColor Cyan
    
    # Check alternative SKUs
    $alternativeResults = @()
    
    foreach ($altSku in $AlternativeSkus) {
        foreach ($region in $Regions) {
            $availability = Get-SkuAvailability -Region $region -SkuName $altSku
            $quota = Get-QuotaInfo -Region $region -SkuName $altSku
            
            if ($availability.Available -and $quota.Available -gt 0) {
                $alternativeResults += [PSCustomObject]@{
                    Region = $region
                    SKU = $altSku
                    QuotaAvailable = $quota.Available
                    QuotaPercentage = "$($quota.Percentage)%"
                }
            }
        }
    }
    
    if ($alternativeResults.Count -gt 0) {
        Write-Host "✅ Alternative SKUs available:`n" -ForegroundColor Green
        $alternativeResults | Sort-Object -Property Region, SKU | Format-Table -AutoSize
        
        $topChoice = $alternativeResults | Sort-Object -Property QuotaAvailable -Descending | Select-Object -First 1
        Write-Host "`n💡 Top Recommendation:" -ForegroundColor Cyan
        Write-Host "   Region: $($topChoice.Region)" -ForegroundColor White
        Write-Host "   SKU: $($topChoice.SKU)" -ForegroundColor White
        Write-Host "   Available Cores: $($topChoice.QuotaAvailable)" -ForegroundColor White
        Write-Host "`n   Update parameters.demo.bicepparam:" -ForegroundColor Yellow
        Write-Host "   param vmSize = '$($topChoice.SKU)'" -ForegroundColor Green
        
        if ($topChoice.Region -ne 'swedencentral') {
            Write-Host "`n   Or consider deploying in: $($topChoice.Region)" -ForegroundColor Yellow
        }
    }
    else {
        Write-Host "❌ No alternative SKUs available in specified regions" -ForegroundColor Red
        Write-Host "`n💡 Suggestions:" -ForegroundColor Cyan
        Write-Host "   1. Request quota increase: https://aka.ms/azquota" -ForegroundColor White
        Write-Host "   2. Try different regions (e.g., northeurope, westeurope)" -ForegroundColor White
        Write-Host "   3. Use smaller SKUs (Standard_B1s)" -ForegroundColor White
    }
}

Write-Host "`n"
