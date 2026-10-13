# How to use your Codex skills

Paste the examples below into Codex chat. These are chat prompts, not PowerShell commands. Start a prompt with `$skill-name`; in Codex CLI or the IDE extension, you can also use `/skills` or type `$` to select a skill. If a skill does not appear after a change, restart Codex. [Official skill guidance](https://learn.chatgpt.com/docs/build-skills)

Replace `ABC` with your actual customer folder. The skill will ask for environment names and other missing details.

| Task | Skill |
|---|---|
| Prepare input and Bicep parameters for a new iCore environment | `$new-icore-deployment-params` |
| Compare production database/archive disk settings with Azure | `$sync-icore-production-disks` |

## New iCore deployment parameters

Uses the current BR0 examples in `C:\GIT\ctg-infra-azure-bicep`. It works in two passes.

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

## Where to maintain the skills

Edit the master folders in `C:\GIT\codex-skills-uo\.agents\skills`. Your personal folder, `C:\Users\ouros\.agents\skills`, links to those masters so Codex can discover them across workspaces. [Discovery locations](https://learn.chatgpt.com/docs/build-skills)
