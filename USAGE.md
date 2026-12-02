# How to use your Codex skills

Paste the examples below into Codex chat. These are chat prompts, not PowerShell commands. Start a prompt with `$skill-name`; in Codex CLI or the IDE extension, you can also use `/skills` or type `$` to select a skill. If a skill does not appear after a change, restart Codex. [Official skill guidance](https://learn.chatgpt.com/docs/build-skills)

Replace `ABC` with your actual customer folder. The skill will ask for environment names and other missing details.

| Task | Skill |
|---|---|
| Prepare input and Bicep parameters for a new iCore environment | `$new-icore-deployment-params` |
| Compare production database/archive disk settings with Azure | `$sync-icore-production-disks` |
| Compare all declared NetworkDefinition YAML settings with Azure | `$sync-icore-network-definition` |
| Compare DR AKS parameters with a specified live cluster | `$sync-icore-dr-aks-params` |

## New iCore deployment parameters

Uses the current BR0 examples in `C:\GIT\ctg-infra-azure-bicep`. First, the skill asks "New tenant or existing tenant?", and asks for a full output folder path such as `C:\GIT\ctg-infra-azure-bicep\iCore\TST`. It reuses answers already supplied and waits for your further instructions for the selected type before creating environment files. It then works in two passes.

### Start by creating the input file

```text
$new-icore-deployment-params
Prepare a new iCore production environment in C:\GIT\ctg-infra-azure-bicep\iCore\ABC.
Create environment-input.yaml first and stop so I can fill it in.
```

Fill the YAML with the customer/environment names, subscription, main and SQL-backup regions, network details, identity values and machine requirements. The skill asks about missing information and confirms the machine inventory on every run; the default SQL nodes are DB01 and DB02.

### Continue after filling the input

```text
$new-icore-deployment-params
I have filled C:\GIT\ctg-infra-azure-bicep\iCore\ABC\environment-input.yaml.
Validate the input, ask about missing values and confirm the final machine inventory before generating the bootstrap and full parameter files.
```

The chosen folder receives `<instance>_params_bootstrap.json` and `<instance>_params_full.json`. The skill runs its local validator and reports any remaining placeholders or deployment blockers. Deploying Azure resources requires a separate request.

Parameter generation is offline: local templates, supplied inputs, and local checks only. Azure MCP queries and other live Azure checks run only when you explicitly request them.

[Full skill instructions](.agents/skills/new-icore-deployment-params/SKILL.md)

## Production disk configuration drift

Uses Azure MCP to read disk size, configured IOPS, bandwidth and SKU. The default configuration root is `C:\GIT\ctg-infra-environment-configurations\Environment Instance\iCore`; the scope is production `iCore_iCXXXPR_Configuration.ps1` files and their database/archive SQL nodes.

### Audit all production environments

```text
$sync-icore-production-disks
Check all iCore production DB and archive disk configurations against Azure MCP.
Show the drift plan first. Do not change any files yet.
```

### Preview one environment

```text
$sync-icore-production-disks
Check only icbahpr against Azure MCP and show the exact proposed diff before changing its configuration file.
```

### Apply a reviewed diff and move to the next preview

After checking the displayed BAH diff, reply:

```text
Apply only the BAH diff you just showed. Then show the MAN diff before editing it.
```

Each environment needs approval for its exact diff. The skill asks about temporary disks and uncertain role/mount mappings, verifies the file and Azure values before editing, and checks the resulting PowerShell. It changes local configuration files; Azure resource changes require a separate request.

[Full skill instructions](.agents/skills/sync-icore-production-disks/SKILL.md)

## Network definition drift

Uses Azure MCP and checks every declared section: VNet/subnets, internal frontends, VM IPs, VPN, public gateways/load balancers, outbound IPs, and populated CDN or other sections. Unavailable evidence is reported as unverified. Each run reports drift first; you choose the exact fixes and whether to update YAML or Azure afterward.

Provide four values per environment: **tenant ID, subscription ID, resource group name, and full YAML path**. Environment prefix, resource mappings, exclusions with reasons, additional dependency scopes, and an existing VM resource ID for query context are optional when discovery needs help.

### Audit one environment

```text
$sync-icore-network-definition
Tenant ID: cce7ce0d-e25b-4cb2-9670-c988f321b18c
Subscription ID: f429fb79-498a-49aa-b765-61c6656c63df
Resource group: icarppr-rg-malaysiawest
YAML: C:\GIT\ctg-infra-environment-configurations\NetworkDefinition\icarppr_NetworkDefinition.yaml
Check every declared section through MCP. Report drift first; do not change anything.
```

### Audit several environments

Copy [the targets manifest example](.agents/skills/sync-icore-network-definition/assets/targets.example.yaml) to your own input file, replace the example values, and add one target per environment. The manifest can be reused on later runs; Azure values are retrieved again each time.

```text
$sync-icore-network-definition
Audit every target in C:\tmp\network-audit-targets.yaml using MCP.
Check all declared sections and report drift and unverified fields for every target.
I will choose fixes after reviewing the report.
```

For a folder-wide audit, provide the NetworkDefinition directory and the resource-group mapping for its files. The skill asks about missing or ambiguous mappings instead of guessing. It creates no schedule unless requested.

After a report, select entries and direction, for example: "Prepare the YAML diff for the missing dbz3 subnet and db03 IPs in icarppr only; leave the other entries unchanged." Review that concrete diff before approving application. Azure changes need an explicit resource change plan and approval; read-only MCP access cannot execute them.

[Full skill instructions](.agents/skills/sync-icore-network-definition/SKILL.md)

## DR AKS parameter drift

Checks all settings in the selected SYS, LAT, BAH or SEB JSONC file under `C:\GIT\ctg-infra-azure-bicep\iCore\DR_AKS` using Azure MCP. Tenant IDs, subscription IDs and discovery prefixes are saved in [environment-targets.json](.agents/skills/sync-icore-dr-aks-params/references/environment-targets.json). Name the environment; the skill discovers the actual AKS cluster and resource group without asking for these saved IDs again. If several clusters match, it asks which cluster to audit. Add mappings when new environments are introduced.

```text
$sync-icore-dr-aks-params
Environment: SEB
Audit all JSONC settings using the saved tenant/subscription mapping.
Discover the AKS cluster through MCP and show results only; make no changes.
```

The skill checks node pools, versions, networking, API access, group authorization and the attached NSG. It asks about ambiguous pool/group mappings, autoscaled node counts and differences that may be intentional DR settings. After reviewing the diff, reply `Apply the SEB diff you just showed`. It verifies the local edit, then asks before continuing to another environment. Azure resources and Bicep templates are outside this skill's update scope.

[Full skill instructions](.agents/skills/sync-icore-dr-aks-params/SKILL.md)

## Where to maintain the skills

Edit the master folders in `C:\GIT\codex-skills-uo\.agents\skills`. Your personal folder, `C:\Users\ouros\.agents\skills`, links to those masters so Codex can discover them across workspaces. [Discovery locations](https://learn.chatgpt.com/docs/build-skills)
