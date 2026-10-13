param(
  [Parameter(Mandatory)][string]$BootstrapPath,
  [Parameter(Mandatory)][string]$FullPath,
  [string[]]$ExpectedVmNames,
  [string[]]$BootstrapBicepPaths,
  [string]$FullBicepPath
)

$issues = @()
# Load and parse both parameter files.
try {
  $bootstrapText = Get-Content -LiteralPath $BootstrapPath -Raw -ErrorAction Stop
  $fullText = Get-Content -LiteralPath $FullPath -Raw -ErrorAction Stop
  $bootstrap = $bootstrapText | ConvertFrom-Json -ErrorAction Stop
  $full = $fullText | ConvertFrom-Json -ErrorAction Stop
} catch { Write-Output "FAIL: Cannot read or parse JSON: $($_.Exception.Message)"; exit 1 }

$bp = $bootstrap.parameters
$fp = $full.parameters
$general = $fp.general.value
$envName = $general.envname
$operatorName = $general.op1name
$shared = $general.envshortname
$location = $general.location
$subscription = $general.subscriptionid
if ([string]::IsNullOrWhiteSpace($general.bkpsalocation)) { $issues += 'Full file missing general.bkpsalocation' }
# Check the bootstrap/full parameter shapes and Key Vault references.
if (@($bp.PSObject.Properties.Name | Where-Object { $_ -notin @('general', 'EntraIDData') }).Count -or
    @($bp.PSObject.Properties.Name).Count -ne 2) { $issues += 'Bootstrap must contain only general and EntraIDData' }
foreach ($key in @('compute','general','EntraIDData','network','aks','redis','rsv','dbvmsconfig')) {
  if ($key -notin $fp.PSObject.Properties.Name) { $issues += "Full file missing $key" }
}
if ($bp.general.value.envname -ne $envName -or $bp.general.value.envshortname -ne $shared -or
    $bp.general.value.location -ne $location) { $issues += 'Bootstrap and full environment values differ' }

$vaultId = "/subscriptions/$subscription/resourceGroups/$shared-rg-$location/providers/Microsoft.KeyVault/vaults/$shared-keyvault01"
foreach ($key in @('adminpassword','appgwcertdata','dsrmpassword','vpnsharedkey')) {
  if ($key -in $bp.PSObject.Properties.Name) { $issues += "Bootstrap contains $key" }
  if ($fp.$key.reference.keyVault.id -ne $vaultId -or -not $fp.$key.reference.secretName) {
    $issues += "Invalid Key Vault reference: $key"
  }
}

# Check the confirmed VM inventory and each IP against its subnet.
$names = @($fp.compute.value.vm | ForEach-Object { $_.name }) +
  @($fp.dbvmsconfig.value | ForEach-Object { "$envName-$($_.name)" })
if (-not $ExpectedVmNames) {
  $ExpectedVmNames = @('aa01','apm01','db01','db02','dc01','dc02','rdh01','rdh02' | ForEach-Object { "$envName-$_" }) +
    @('apa01','apa02','bo01','bo02','rq01','rq02','rq03' | ForEach-Object { "$operatorName-$_" })
}
if ($names.Count -ne $ExpectedVmNames.Count -or
    @(Compare-Object $names $ExpectedVmNames).Count) { $issues += 'VM list differs from confirmed inventory' }
if (@($names | Group-Object | Where-Object Count -gt 1).Count) { $issues += 'Duplicate VM names' }

$subnets = @{}
foreach ($item in $fp.network.value.prod.vnet.subnets) { $subnets[$item.name] = $item.addressPrefix }
$ips = @()
function Check-Subnet([string]$ip, [string]$subnetId, [string]$label) {
  $script:ips += $ip
  $cidr = $script:subnets[$subnetId.Split('/')[-1]]
  if (-not $cidr -or $cidr -notmatch '^\d+\.\d+\.\d+\.0/24$' -or
      -not $ip.StartsWith(($cidr.Split('.')[0..2] -join '.') + '.')) {
    $script:issues += "IP outside assigned subnet: $label ($ip)"
  }
}
foreach ($vm in $fp.compute.value.vm) { Check-Subnet $vm.privateIp $vm.subnetId $vm.name }
foreach ($db in $fp.dbvmsconfig.value) {
  foreach ($ip in @($db.ip,$db.ag01ip,$db.ag02ip)) { Check-Subnet $ip $db.subnet $db.name }
}
if (@($ips | Group-Object | Where-Object Count -gt 1).Count) { $issues += 'Duplicate private or AG IPs' }

# Find stale IDs and values that still block deployment.
$validRg = "^/subscriptions/$subscription/resourceGroups/($shared-rg-$location|$envName-rg-$location)/"
foreach ($id in ([regex]::Matches($fullText, '/subscriptions/[^" ]+') | ForEach-Object Value)) {
  if ($id -notmatch $validRg) { $issues += "Wrong Azure resource ID: $id" }
}
if ($envName -ne 'icbr0pr' -and $fullText -match 'icbr0|icesppr|brazilsouth|a397fac8-f178-4534-963e-dca9dd49beaa') {
  $issues += 'BR0 names or IDs remain'
}
if (($bootstrapText + $fullText) -match '__REPLACE_WITH_|TEST_ONLY_|00000000-0000-4000-8000-') {
  $issues += 'Mock values or placeholders remain'
}

# Check parameter names against any supplied Bicep entrypoints.
foreach ($path in @($BootstrapBicepPaths) + @($FullBicepPath) | Where-Object { $_ }) {
  $keys = if ($path -eq $FullBicepPath) { $fp.PSObject.Properties.Name } else { $bp.PSObject.Properties.Name }
  $declared = [regex]::Matches((Get-Content -LiteralPath $path -Raw), '(?m)^param\s+(\w+)\s+') | ForEach-Object { $_.Groups[1].Value }
  $extra = @($keys | Where-Object { $_ -notin $declared })
  if ($extra.Count) { $issues += "$path does not declare: $($extra -join ', ')" }
}

if ($issues.Count) { $issues | ForEach-Object { "FAIL: $_" }; exit 1 }
'PASS: local parameter checks passed'
exit 0
