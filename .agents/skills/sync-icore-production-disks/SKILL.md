---
name: sync-icore-production-disks
description: Audit and reconcile iCore production NonOSDisk configuration with live Azure MCP disk size, IOPS, bandwidth and SKU. Use for database/archive disk drift checks and per-environment diff reviews; this workflow does not deploy Azure resources.
---

# Sync iCore production disk configuration

Compare live Azure managed disks with production PowerShell configuration, then apply only the exact changes the user approves.

## Scope

- Default configuration root: `C:\GIT\ctg-infra-environment-configurations\Environment Instance\iCore`. Use a different root or customer scope when the user specifies it.
- Allow only filenames matching `^iCore_iC[A-Za-z]{3}PR_Configuration\.ps1$`, case insensitive. Match the filename, not the directory name or a substring. Expand this boundary only on explicit user instruction.
- Include Azure DB nodes and archive SQL-server nodes. Resolve the effective hosting type from the wildcard node and each node's overrides.
- Files without DB/archive nodes need no disk blocks; application environments may share databases. Determine this from the current files instead of a fixed customer exclusion list.
- Report scoped OnPrem/AWS/GCP nodes and inaccessible Azure resources as unverified. Do not supply Azure-derived values for them.
- Keep reports and diffs limited to scoped production files. Stage audit artifacts outside the repository, for example in a task folder under `C:\tmp`.

## Read-only audit and plan

1. Read configuration with PowerShell AST; never dot-source or execute it. Extract environment identity, default/node hosting, SQL nodes, `NonOSDisk` fields and source line numbers. Resolve only known string substitutions such as `$EnvironmentName`; ask about other unresolved expressions. Record original file hashes and encoding/newlines.
2. Use Azure MCP for Azure reads. Discover current tool commands/schemas. For an all-environment request, enumerate configured tenants and subscriptions per tenant; for a named environment, use its verified scope. Send explicit tenant/subscription on resource reads. Do not switch to local Azure CLI/login without authorization.
3. Retrieve VMs and managed disks using the current equivalents of `compute_vm_get` and `compute_disk_get`. Prove disk ownership with the VM resource ID and `ManagedBy` or VM data-disk IDs. Include owned disks on deallocated VMs; do not use `DiskState == Attached` as the sole gate. Exclude OS disks using resource/VM evidence, not just a name guess.
4. Compare configured disk size, read/write IOPS, read/write bandwidth and SKU. Do not substitute measured utilization, bursting peaks, VM limits, SKU maximums or deployment-template defaults. Missing Azure fields are unknown, not zero.
5. Map resource names to existing logical aliases. Preserve each disk's actual values even when replicas differ. Report missing blocks/entries, numeric/SKU drift, unmatched configuration entries, extra owned disks and unresolved mappings.
6. Flag temporary/restore disks and ask whether they belong in permanent configuration; do not silently include or exclude them. Read [disk-layout.md](references/disk-layout.md) when resolving roles or adding entries. Azure metadata does not verify guest mount paths.
7. Present a concise plan listing exact production files/nodes and each proposed addition or before/after value. Ask about material uncertainties and the next environment. Remain read-only until the user approves a concrete diff.

## Preview and approval: one environment at a time

- Follow the user's chosen environment order. Recheck current source and Azure targets before preparing that environment's preview.
- Create a complete unified `.diff` with actual additions/removals and enough context to identify the node and disk. Show the actual diff in chat, including full new blocks; a summary or file link alone is insufficient.
- Parse the proposed PowerShell in memory without executing it. When in Git, use `git apply --check` against the preview; this is a check, not an application.
- Ask whether to apply that exact environment's diff, then stop. A request to show a diff does not approve editing. Approval for one environment does not approve other environments.
- Approval belongs to the current run and preview. Never reuse approval or performance values from a previous conversation.

## Apply the approved diff and verify

1. Re-read the relevant Azure disk properties and compare them with the approved preview snapshot; also confirm the raw source hash still matches its baseline. If the file or target values changed, regenerate and show the revised diff for approval instead of overwriting or expanding the approved change.
2. Apply only the approved environment's changes. Preserve the original encoding/BOM, line endings and unrelated formatting. Preserve logical aliases, existing mount paths, DSC selection and `IncludeNonOSDisk` behavior.
3. Parse the written PowerShell without executing it, compare every approved disk field, and prove the actual changes match the preview with no extra edits. Use `git diff --check` when available. Verify other completed environments remain unchanged during this step.
4. Summarize the result briefly and ask whether to preview the next environment. After the last one, validate the complete scoped disk inventory and report completion.

This skill changes local configuration only. Azure resource changes, deployment, commits and pushes require a separate explicit request.
