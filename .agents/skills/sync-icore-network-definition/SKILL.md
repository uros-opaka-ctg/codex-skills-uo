---
name: sync-icore-network-definition
description: Audit iCore NetworkDefinition YAML against live Azure through MCP, covering every declared section, then prepare and apply only the drift fixes selected for the current run. Use for recurring single-environment or batch network configuration reconciliation.
---

# iCore network definition drift

Compare current Azure network configuration with the supplied YAML. Report drift first; let the user choose the fixes and their direction each run. A prior audit or approval is not a current baseline.

## Model reminder

At the start of each audit, before Azure calls, display once: "Model reminder: consider switching to GPT-6 Luna (High reasoning) for this audit."

This is an advisory reminder. Do not switch models automatically, delegate to another model, or pause for confirmation solely because of this reminder.

## Inputs

Require these for each target, supplied in chat or a targets manifest:

- `tenant_id`
- `subscription_id`
- `resource_group`
- `yaml_path`

Optional: `environment_prefix`, explicit resource/field mappings, dependencies in additional authorized scopes, exclusions with reasons, and `query_context_resource_id` when no suitable query context can be discovered.

Use [assets/targets.example.yaml](assets/targets.example.yaml) for batch input. The usual YAML directory is `C:\GIT\ctg-infra-environment-configurations\NetworkDefinition`. Do not infer a resource group solely from a filename. For a folder-wide request, inventory the files first and resolve a tenant/subscription/resource-group mapping for every target before its Azure audit. Reuse an unambiguous scope already supplied in the current conversation.

Defaults: audit mode, every declared section, MCP-only Azure reads, no scheduling, no edits. Do not resume an earlier stopped audit while creating or maintaining this skill.

## Audit

1. Read applicable repository instructions and the complete YAML. Use a YAML parser without executing configuration code, rejecting malformed YAML and duplicate mapping keys. Record the source hash, original bytes/encoding/newlines, and source locations. A blank or comment-only file has no usable baseline; report it instead of claiming a match.
2. Enumerate all YAML paths, including nested values and lists. Read [references/comparison.md](references/comparison.md) for the supported meanings and ambiguity rules. Every declared field needs a coverage status; unfamiliar populated fields remain unverified until a mapping is established. Empty/TBD values and descriptive metadata are identified separately, never silently treated as configuration matches.
3. Discover current MCP commands and schemas. Verify the target subscription belongs to the supplied tenant and obtain resource IDs using explicit tenant/subscription/resource-group arguments. Use Azure resource IDs and actual ownership links to resolve the environment before comparing names or IPs.
4. Read [references/azure-mcp.md](references/azure-mcp.md) and collect current properties. Its tenant-aware Monitor `arg("").Resources` route worked in this environment even without a Log Analytics workspace. An ordinary ARM query returning no rows in another tenant does not establish absent resources or missing permissions. Do not change authentication, MCP configuration, default subscriptions, or use CLI/browser fallbacks without a new user instruction.
5. Compare every declared section and resolve referenced resources. Check missing and extra resources within each resolved environment resource set, as well as changed values. Report dependencies outside the authorized scope as unverified. In shared resource groups, prove environment ownership before treating a resource as an extra.
6. Confirm evidence completeness: relevant inventory IDs equal the union retrieved by the collectors; inspect partial errors and all pagination/batch limits. Missing evidence is unverified, not absence. Build a coverage ledger with YAML path, expected value, actual value, status, and evidence resource/property or reason. Keep any temporary audit evidence outside the configuration repositories and omit credentials/tokens.
7. Present a concise report per environment: scope, verified differences, matching counts, and unverified/unspecified fields. Include exact IPs/CIDRs, resource identities, and source paths for drift. Never say everything matches while any declared configuration remains unverified. For batches, summarize all requested targets before starting fixes unless the user requests another order.

## Choose fixes after the report

Ask which entries to fix and whether the chosen changes should update YAML, Azure, or both. Prepare a concrete diff or resource change plan for that selection before requesting approval. Do not infer the source of truth from a discrepancy, and do not turn extra-resource findings into automatic deletion plans.

If the user already approves a specific displayed diff/plan, proceed within that approval without asking again. Approval does not carry to another run, unreviewed entries, new scopes, or changed values.

### Selected YAML fixes

- Re-read the source and affected live properties before applying. If either differs from the reviewed baseline, show the revised diff and get the user's decision.
- Apply only the selected entries to the selected files. Preserve comments, logical keys, ordering, encoding, newlines, unrelated sections, and the user's working changes. Do not reserialize the whole document merely to update a few values.
- Parse the result and recompare every changed field. Validate added mappings and IP/subnet relationships, then use `git diff --check` when available and verify the actual diff contains only the approved changes.
- A legacy key such as `ilbfrontendips.iappgw` can refer to an Application Gateway. Show that semantic mismatch explicitly; do not silently move it or invent a schema migration.

### Selected Azure fixes

- Confirm the exact resources, desired values, authoritative configuration and intended direction. Identify the owning IaC/deployment workflow and relevant network dependencies before proposing a change.
- Prepare a targeted, reviewable change plan and appropriate preflight/what-if using the available tools. The audit does not authorize a deployment, resource deletion, or connectivity change. Execute only the exact Azure changes explicitly approved for this run and only with authorized write capabilities.
- If MCP is read-only or the owning workflow is unresolved, report that execution is unavailable and leave a concrete plan; do not seek another identity or bypass the read-only connection.
- Re-read the affected resources afterward, verify the selected outcomes, and report any remaining drift. A template edit or successful preflight alone is not a successful Azure fix.

Do not commit, push, schedule future runs, or edit unrelated configuration unless separately requested.
