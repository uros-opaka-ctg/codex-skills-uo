# BR0 source field guide

This is a pointer to the current BR0 files, not a frozen replacement for them. Reinspect the source files on each run.

- `icbr0pr_params_bootstrap.json` contains only `general.value.envname`, `envshortname`, `location`, and `EntraIDData.value.keyvaultAdminsObjectId` under the standard deployment-parameters wrapper. It contains no Key Vault references.
- `icbr0pr_params_full.json` has top-level `adminpassword`, `appgwcertdata`, `dsrmpassword`, `vpnsharedkey`, `compute`, `general`, `EntraIDData`, `network`, `aks`, `redis`, `rsv`, and `dbvmsconfig` parameters.
- `general.value.envname` is the instance (`icbr0pr`); `envshortname` is the shared prefix (`icbr0`); `op1name` is the operator (`icesppr`). `subscriptioname` is the key spelling in the source. Confirm the deployment interface before renaming it.
- `general.value.bkpsalocation` is in the full BR0 file (`southcentralus`), separate from `general.value.location` (`brazilsouth`). It is absent from bootstrap. The SQL backup storage Bicep uses `general.bkpsalocation` for `sa_location`. Ask for the new environment's backup storage region.
- `compute.value.vm` contains 13 non-DB machines: six instance-prefixed VMs and seven operator-prefixed VMs. `dbvmsconfig.value` contains DB nodes separately.
- The default SQL setup is exactly `db01` and `db02`. Add `db03` or another DB node only when the user requests it. Check every DB subnet and IP against the generated network plan.
- The user-confirmed standard production subnet ranges are AA `10.112.12.0/24`, operator APA/app `10.112.4.0/24`, and operator RQ `10.112.8.0/24`. The BR0 source may have older ranges for these three subnets. Keep the corresponding VM IPs and apply the corrected subnet ranges when generating; validate every VM IP against its assigned subnet.
- The BR0 APM VM subnet ID names an `es` subnet, while the network section defines an `apm` subnet. Use the defined APM subnet for the APM VM and validate its IP against that subnet.
- The full file has Key Vault references in the shared RG. Its `appgwcertdata` secret is `cloudflarecdnsscert`; do not impose the older generator's `<short>cloudflarecdn` convention.
- BR0's `network.value.stage` is empty. A request for stage needs a separately confirmed design and cannot be inferred from this file.
- The BR0 resource-group Bicep creates `<envshortname>-rg-<location>` and `<envname>-rg-<location>`. The Key Vault Bicep scopes the vault to the shared RG.
- The intended deployment flow uses the same bootstrap file for both resource-group and Key Vault creation. The current BR0 resource-group and Key Vault entrypoints both declare `general` and `EntraIDData`, matching the file. Check the target entrypoints on each run because Azure rejects parameter names not declared in a template.
