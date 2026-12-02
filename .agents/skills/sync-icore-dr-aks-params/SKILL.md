---
name: sync-icore-dr-aks-params
description: Audit all iCore DR_AKS JSONC parameter settings against a specified live AKS cluster using Azure MCP, then update the selected environment file after reviewing its diff. Supports SYS, LAT, BAH and SEB; changes local parameters only.
---

# Sync iCore DR AKS parameters

Use the saved environment mappings and any cluster details supplied in the user's agent info, chat or selected input file. Compare **all settings**, including uncommented fields. Comments explain intent; they do not limit coverage. Work one environment at a time and ask before proceeding to the next step or environment. Creating or maintaining this skill does not itself start an Azure audit; continue a pending audit when the user has supplied its missing inputs.

## Target and inputs

Default directory: `C:\GIT\ctg-infra-azure-bicep\iCore\DR_AKS`.

| Environment | Parameter file |
|---|---|
| SYS | `SYS_dr_aks_params.jsonc` |
| LAT | `LAT_dr_aks_params.jsonc` |
| BAH | `BAH_dr_aks_params.jsonc` |
| SEB | `SEB_dr_aks_params.jsonc` |

Read [environment-targets.json](references/environment-targets.json) before asking for target details. These are user-supplied tenant/subscription mappings and discovery prefixes, retained for future runs. Reuse them without asking the user to supply or confirm them again. Add future environments when the user provides their mappings.

For a saved environment, discover AKS clusters through Azure MCP with its explicit tenant and subscription. Match the saved prefixes against the usual `<prefix>-aks0x` naming convention, then obtain the actual cluster name, resource group and resource ID from the returned resources. The suffix is a discovery pattern, not a literal name or permission to choose the highest number. A unique matching cluster can be used without another scope question; multiple plausible clusters need only a cluster-selection question. A supplied exact cluster ID/name takes precedence within the selected scope.

For an unknown environment, ask for its tenant/subscription and cluster prefix or exact identity. Reuse explicit pool mappings and intentional DR overrides when supplied. A separate cluster for the NSG lookup is optional when the recovery workflow needs one. Ask only for genuinely missing or ambiguous information. Discovery/authentication failure does not invalidate a saved mapping or justify replacing it with another environment's IDs. Refresh live cluster data each run; preserve the saved user-provided scope until the user changes it.

## Step 1: Audit and prepare the diff

1. Read applicable repository instructions, the complete selected JSONC and its current Bicep consumers: `1_dr_deploy_aks.bicep`, `2_dr_deploy_aks_nsg_rules.bicep`, `modules/aks.bicep` and `modules/aks_authorization.bicep`. Record original bytes/hash, encoding, BOM and newlines; preserve existing user changes. Parse JSONC with a comment-aware parser and reject malformed input or duplicate keys. Do not remove comments with a broad regex: URLs and quoted strings may contain `//`.
2. Read [field-mapping.md](references/field-mapping.md). Enumerate every parameter leaf, including nested objects and arrays; also classify `$schema` and `contentVersion`. Inspect the current consumers if fields or their meanings have changed. Unfamiliar fields remain unverified until resolved.
3. Use Azure MCP only for live reads. Follow [azure-mcp.md](references/azure-mcp.md), discovering current commands/schemas and verifying tenant/subscription/cluster identity. Collect the cluster, all its node pools, relevant role assignments, and actual NSG attachment evidence. Follow the cluster's `nodeResourceGroup` and resource references within the selected tenant/subscription; ask before extending to an unrelated subscription or tenant. Do not use local Azure CLI, Az PowerShell, kubectl, browser access, credentials or deployments as fallbacks.
4. Map pools by explicit user mapping or an unambiguous `mode: System` / `mode: User` match. Report additional pools. Multiple candidates require a decision; never select the first or combine their counts. Missing/incomplete evidence is unverified, not zero, empty or a confirmed missing resource. Check pagination, truncation and partial errors before claiming completeness.
5. Compare using the field reference. Separate observed differences from intentional DR choices, autoscaler observations, representation differences, unused parameters and settings this schema cannot express. Flag Bicep constants that conflict with copying a live value; a JSONC edit cannot repair those constants. Ask about material uncertainties before including their values in a patch. Continue auditing independent fields while a question is pending.
6. Report the exact cluster ID, selected file, evidence collection time and a concise table: JSONC path, file value, live value, status, evidence property or reason. Account for all leaves with `match`, `drift`, `unverified`, `intentional override`, `local metadata` or `unused parameter`. Report matching counts and unresolved entries without dumping unnecessary payloads. Do not claim a complete match with unresolved settings.
7. Prepare a concrete unified diff for verified, representable changes from live Azure into this file. Include relevant context and complete changed arrays/objects. For uncertain or intentionally different values, ask whether to retain or copy them; do not silently overwrite the DR design. If there are no safe changes, report why. Show the actual proposed diff and ask whether to apply it, then stop. Respect an existing explicit approval of that exact displayed diff without asking again.

For multiple environments, use the user's order and ask before moving to the next. If no order is supplied, use SYS, LAT, BAH, SEB for the requested targets. An audit-only request ends at the report without applying changes.

## Step 2: Apply and verify

1. After approval, re-read the source hash and affected Azure properties. If either changed, show a revised diff and obtain a new decision. Autoscaler movement does not justify silently changing an approved count.
2. Apply only the reviewed entries in the selected file. Use path-specific edits; identical key names occur in both pools and elsewhere. Preserve comments, key order, encoding/BOM, line endings and unrelated working changes. Do not reserialize the entire JSONC just to replace values.
3. Parse the result again and recompare the approved values. Check scalar types, CIDR/DNS relationships, count/min/max consistency when applicable, pool/version compatibility, and the resource-name consequences of changed identity/region fields. Verify the actual patch against the approved preview and run `git diff --check` when available. Ensure other environment files are unchanged by this run.
4. Briefly report the edited file, changed fields and unresolved differences. State that validation was local parameter validation; deployment readiness and live Azure changes were not verified. Ask whether to proceed to the next environment or stop when the requested scope is complete.

This workflow edits local parameter files only. Do not change Bicep, run the deployment script, change Azure resources, commit, push or schedule runs unless separately requested.
