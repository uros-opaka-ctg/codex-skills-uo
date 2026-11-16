---
name: new-icore-deployment-params
description: Interview the user and create bootstrap and full Azure Bicep JSON parameter files for a new iCore customer environment in a new or existing Azure tenant, using the BR0 files as structural examples. Use when preparing new production or stage environment parameters; deployment scripts and Azure deployment are separate tasks.
---

# New iCore deployment parameters

Start by establishing the deployment type, full output path, and the user's instructions for that type. Then create parameter files in two passes. The first pass creates an environment folder and a YAML input file for the user to fill. The second pass begins only after the user says the file is populated; then validate it, ask targeted follow-up questions, and generate the parameter files. Read the current BR0 source files before generating:

- `C:\GIT\ctg-infra-azure-bicep\iCore\BR0\icbr0pr_params_bootstrap.json`
- `C:\GIT\ctg-infra-azure-bicep\iCore\BR0\icbr0pr_params_full.json`

Read [BR0 field guide](references/br0-field-guide.md) for the source's actual structure and known exceptions. Do not substitute the older SEB/SYS template or the separate `new-env-params-generator` skill without the user's direction. Keep this skill focused on parameter files; the user will supply requirements for other files later.

## Offline workflow

Generate and validate parameter files using local repository files and user-supplied inputs. Skip Azure MCP queries, other cloud lookups, and Azure CLI or PowerShell calls to Azure unless the user explicitly requests live checks. Do not query subscriptions, tenants, Entra objects, policy assignments, resource inventory, or best-practice tools as prerequisites for this skill. Check supplied values locally; ask for missing information or use explicit draft placeholders when authorized. Report Azure compatibility and resource existence as unverified unless the user requests a separate live check.

## Start: select deployment type and output path

Ask the user:

1. **New tenant or existing tenant?** Offer exactly two options: **new tenant** (`new_tenant`) or **existing tenant** (`existing_tenant`). This choice describes the Azure tenant, not whether the environment already exists.
2. **What is the full output folder path?** For example: `C:\GIT\ctg-infra-azure-bicep\iCore\TST`. Require a full absolute directory path rather than a folder name or relative subfolder.

Reuse explicit answers already supplied in the request or input file, and ask only for missing or ambiguous values. Do not infer the deployment type from an environment name or an existing directory. Ask for the user's further instructions for the selected deployment type and wait for their reply before creating or modifying environment files. Reuse instructions already supplied; an explicit answer that there are no additional instructions is sufficient. The user will define the requirements for each type; do not invent differences between them.

## First pass: create the input file

Resolve the full output path supplied by the user and confirm it is inside `C:\GIT\ctg-infra-azure-bicep`. If the folder already exists, inspect it and ask before replacing any existing input file. Create the folder and copy [environment-input.template.yaml](assets/environment-input.template.yaml) into it as `environment-input.yaml`. Fill `deployment.type`, `deployment.output_directory`, and `deployment.instructions` from the confirmed answers, using `none` for instructions only when the user explicitly says there are none. Prefill other facts explicitly supplied by the user. Do not create parameter files in this pass. Tell the user the input file path and wait for the user to say it is populated.

## Second pass: review the input and generate

Read `environment-input.yaml` from the chosen folder. Check the deployment type, full output path, and deployment-specific instructions first, including when resuming from an older input file without the `deployment` section. If any are missing or ambiguous, complete the initial questions and wait for the user's answers before proceeding. Apply the user's instructions for the selected type to the common workflow below. Treat `null` and empty strings as missing; do not treat a comment or example as an answer. Reuse supplied facts and ask only for missing or ambiguous values in small groups. Always establish:

1. Environment instance name (for example `icbr0pr`), operator name (for example `icesppr`), and the customer or short shared name (for example `icbr0`). Confirm which name applies to shared resources and which applies to operator machines, subnets, NSGs, and backend pools. Never replace one name globally with the other.
2. Subscription ID **and** subscription display name, Azure location, SQL backup storage account location (`general.value.bkpsalocation`), and target tenant if it matters for the selected subscription. Ask for the backup storage region separately; do not assume it matches the main location or inherit BR0's value. Use the subscription ID and display name supplied by the user; clarify any inconsistency without querying Azure. Do not inherit BR0's values.
3. Whether to prepare shared and production resources only, or include stage. Ask for the stage instance name, network plan, and output files if stage is selected. BR0's `network.stage` is empty and is not a stage template.
4. The full output directory established in the first pass. Confirm that `deployment.output_directory` matches the selected destination. Show the resolved absolute destination again before writing parameters, and ask before replacing files already present.
5. On **every run**, ask whether to use exactly the default machine list below or add or remove any nodes. If it changes, ask for additions, removals, role counts, and any nonstandard sizes, disks, availability zones, IPs, or post-deploy behavior. Show the final machine inventory for confirmation before generation.

Default operator machines: `<operator>-apa01`, `apa02`, `bo01`, `bo02`, `rq01`, `rq02`, `rq03`.

Default shared machines: `<instance>-aa01`, `apm01`, `db01`, `db02`, `dc01`, `dc02`, `rdh01`, `rdh02`.

The default SQL setup is exactly two DB nodes: `db01` and `db02`. The BR0 full file expresses most VMs in `compute.value.vm`, but DB VMs are in `dbvmsconfig.value`. Confirm both sections when counting machines. The generated inventory must match the user's confirmed list, even if a source file contains other nodes. Number user-requested additional machines consecutively within their role, such as `db03`. Use an existing machine of the same role as the configuration model, then assign distinct names, IPs, disk names, and role-specific identifiers. For a new DB, explicitly confirm its subnet, IP and AG IPs, zone, size, disk layout, and whether additional subnet, NSG, load balancer, or availability group configuration is needed. Do not copy another node's IPs or assume the next address or zone.

Use the BR0 network IPs, VNet and subnet CIDRs, DNS values, VPN peer IP, and other VPN settings as the baseline, with the corrected production subnet ranges in the BR0 field guide. Check that every VM private IP falls inside the subnet referenced by its subnet ID; stop and ask if any other mismatch appears. The required VPN input is `network.value.vpn.localnetworkgatewayaddressprefix`; ask for it if missing. It must be `10.201.<customer octet>.0/24`, with a numeric octet from 0 through 255; never put literal `XXX` in generated parameters. A requested stage still needs its own confirmed network design. Include AKS, Redis, and Recovery Services vault settings by default; change this only when the user states an exception upfront. Ask for required Entra object IDs, deployer principal, and source-specific URLs or placeholders. Do not carry BR0 customer object IDs, signed URLs, or plaintext secrets into a new customer's files. Do not ask the user to provide plaintext secrets.

For test runs, the user may put clearly marked mock Entra IDs and group names in the input file. Preserve the same ID where one group is referenced in multiple fields. Treat mock identity values as unresolved placeholders in the final report and never call files containing them deployment-ready. Leave SAS URL placeholders until the user provides regenerated URLs; do not copy signed URLs from the source.

## Generate

- Create `<instance>_params_bootstrap.json` from the **bootstrap** source's shape: schema, content version, `general`, and `EntraIDData.keyvaultAdminsObjectId`. It has no Key Vault references. The intended deployment flow uses this same file for resource-group creation and Key Vault creation. Both target Bicep entrypoints must declare `general` and `EntraIDData`, even if the resource-group template does not use `EntraIDData`. Do not derive this file by deleting four references from the full file. If an existing target entrypoint declares only `general`, report the mismatch and update that entrypoint when the user asks to prepare the deployment files; do not call the parameter pair deployment-ready until the mismatch is resolved.
- Create `<instance>_params_full.json` from the **full** source's shape, with the complete environment configuration and four top-level Key Vault references: `adminpassword`, `appgwcertdata`, `dsrmpassword`, and `vpnsharedkey`.
- Set `general.value.bkpsalocation` in the full file to the confirmed SQL backup storage region. The bootstrap source does not contain this field.
- Keep the four BR0 secret names unchanged. Derive each Key Vault reference ID from the confirmed subscription ID, shared RG `<short>-rg-<location>`, and vault `<short>-keyvault01`; do not copy the BR0 resource ID. `EntraIDData.keyvaultAdminsObjectId` is a separate, customer-specific Entra object ID and still needs an answer.
- The shared RG follows `<short>-rg-<location>` and the production RG follows `<instance>-rg-<location>` in the BR0 Bicep source. If stage is requested, confirm its instance and RG naming separately. These names are derived conventions, not user-provided Azure existence proof.
- Rebuild **every Azure resource ID string** from the confirmed subscription, location-based resource group names, instance/shared/operator names, and the referenced resource type. This includes Key Vault IDs, VM and DB subnet IDs, application gateway backend pool IDs, and load balancer backend pool IDs. Check that each referenced subnet or pool name matches a generated definition or an explicitly identified external resource. Do not treat Entra object IDs or principal IDs as derivable Azure resource IDs; obtain those customer-specific GUIDs from the user.
- Transform parsed JSON by field or verified path. Preserve the source structure and unaffected values only after the user confirms they apply. Use ordinary two-space JSON indentation. Give unknown nonstructural values explicit `__REPLACE_WITH_<FIELD>__` placeholders and list them. Stop and ask when an unknown changes the structure, address plan, or deployment behavior.

## Check and hand off

Run [Validate-IcoreParams.ps1](scripts/Validate-IcoreParams.ps1) with both output paths, the confirmed VM names when they differ from the default list, and available Bicep entrypoint paths. Fix structural failures before handoff. Report any remaining mock values or placeholders as deployment blockers. A local pass does not establish Azure deployment compatibility.

Report both output paths, the final VM counts by role, validation results, and unresolved values. State clearly when placeholders or unchecked Bicep interfaces make the files unsuitable for deployment. Do not deploy Azure resources as part of this skill.
