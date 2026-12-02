# Azure MCP collection

Discover schemas when the skill runs; the names below were discovered while authoring it, without querying any cluster. Use explicit tenant and subscription on every command that accepts them. Verify the subscription belongs to the selected tenant, and verify returned resource IDs match the requested cluster before using properties.

## Cluster, pools and roles

The current hierarchical routers accept `intent`, `command`, `parameters`, and `learn: true` for discovery.

```javascript
const scope = {
  tenant: tenantId,
  subscription: subscriptionId,
  "resource-group": resourceGroup,
  cluster: clusterName
};
const cluster = await tools.mcp__azure_mcp__aks({
  intent: "Read the selected AKS cluster for a local DR parameter drift audit",
  command: "aks_cluster_get",
  parameters: scope
});
const pools = await tools.mcp__azure_mcp__aks({
  intent: "Read every node pool in the selected AKS cluster",
  command: "aks_nodepool_get",
  parameters: scope
});
const assignments = await tools.mcp__azure_mcp__role({
  intent: "Read cluster-scoped group role assignments for the DR parameter audit",
  command: "role_assignment_list",
  parameters: { tenant: tenantId, subscription: subscriptionId, scope: clusterId }
});
```

Do not pass a `nodepool` filter when enumerating all pools. The current role listing returns assignments at and beneath the supplied scope, **excluding inherited assignments**; filter scopes precisely. Discover the tenant-aware subscription-list command for membership verification and group/resource inventory commands for dependencies.

## Networking and incomplete properties

Prefer supported direct MCP resource reads with verified tenant context. The current ARM `get_resource` command takes `resourceId`, optional `apiVersion` and `queryParameters`, but has no explicit tenant parameter; do not assume it reaches a non-default tenant. The same applies to ARM `execute_query`. An empty result or authorization error there does not establish that the resource is absent.

Use tenant-aware inventory for the cluster's actual node resource group, then follow VMSS/pool, NIC and subnet resource IDs to NSG associations. Retrieve only relevant network properties and ownership identifiers. When a direct tenant-aware read is unavailable, discover `monitor_resource_log_query`; a resource-context ARG route has been used in this workspace's network audits:

```javascript
const evidence = await tools.mcp__azure_mcp__monitor({
  intent: "Read exact AKS network dependencies for the local DR parameter audit",
  command: "monitor_resource_log_query",
  parameters: {
    tenant: tenantId,
    subscription: subscriptionId,
    "resource-id": queryContextResourceId,
    table: "Resources",
    query: kql,
    hours: 1,
    limit: 1000
  }
});
```

For this fallback, build `kql` from `arg("").Resources`, filtered to the exact subscription, authorized resource groups and inventory IDs. Project ownership/network properties needed for the particular types, such as VMSS `virtualMachineProfile.networkProfile`, NIC `networkSecurityGroup`/`ipConfigurations`, subnet `networkSecurityGroup`, and NSG identity. Resource Graph can lag a direct resource read; flag conflicting or recently changed evidence and avoid applying stale values.

Use an existing, supported resource context from the selected scope; do not invent one. If none is available, ask for a suitable `query_context_resource_id` or mark dependent settings unverified. Do not require a workspace before checking whether the supported resource-context route works. This fallback is conditional, not a claim that every context supports it.

## Evidence checks

- Decode text/structured MCP envelopes and serialized property objects before comparing. Keep missing, null, empty and explicit defaults distinct.
- Handle all exposed pagination and inspect partial errors even when the envelope reports success. Batch exact IDs below provider/query limits and verify the retrieved ID set against relevant inventory. Unaccounted resources or truncated arrays prevent a complete audit claim.
- For an Azure MCP error, consult [MCP troubleshooting](https://aka.ms/azmcp/troubleshooting), correct a known scope/schema mistake, and retry appropriately. If evidence remains unavailable, report affected fields as unverified. Do not change login, credentials, MCP configuration or default subscription.
- Do not collect kubeconfigs, tokens, Key Vault secrets or connection credentials. Referenced Key Vault/ACR identity checks need metadata only. Record safe error codes and resource/property provenance instead of dumping full exception payloads.
