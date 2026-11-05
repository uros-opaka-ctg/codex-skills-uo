# Tenant-aware read-only collection

Discover the live tool schemas rather than assuming the current names and parameters are permanent. Prefer a direct tenant-aware resource GET when the available tools support it. In this environment, the following Azure Monitor route successfully retrieved VNet, subnet, ILB, NIC and Application Gateway properties in a non-default tenant.

## Inventory and context

1. Verify tenant/subscription membership with the current subscription-list tool using the explicit tenant.
2. Obtain the target resource-group inventory with explicit `tenant`, `subscription`, and `resource-group` arguments. Normalize IDs and retain only resource types relevant to declared YAML fields and their dependencies.
3. Choose an existing VM from that authorized inventory as the query context. If none exists, use `query_context_resource_id` supplied by the user or a suitable same-tenant VM already in authorized inventory. Do not invent a VM ID or enumerate unrelated subscriptions to find one.

The ordinary `arm/execute_query` proxy may use a different default tenant and have no per-call tenant parameter. A zero-row result there is not authoritative absence in an explicitly selected tenant. Do not spend repeated calls adding unsupported tenant parameters or change the user's authentication/configuration. A zero-workspace result does not rule out the resource-context method below; it worked with no workspaces in the audited subscription.

## Proven invocation

```javascript
const result = await tools.mcp__azure_mcp__monitor({
  intent: "Read-only NetworkDefinition drift audit",
  command: "monitor_resource_log_query",
  parameters: {
    tenant: tenantId,
    subscription: subscriptionId,
    "resource-id": contextResourceId,
    table: "Resources",
    query: kql,
    hours: 1,
    limit: 1000
  }
});
```

`table` satisfies the tool's required argument. The custom KQL uses `arg("").Resources`; it is not a request for historical IP settings in a Log Analytics table. Confirm this command/schema is still available before calling it.

For current inventory batches, use this query shape with validated GUIDs and properly escaped KQL literals. Insert exact inventory IDs when batching, and keep the subscription and group filters in every query:

```kusto
arg("").Resources
| where subscriptionId =~ 'SUBSCRIPTION-GUID'
| where resourceGroup =~ 'RESOURCE-GROUP-NAME'
| where id in~ ('EXACT-INVENTORY-RESOURCE-ID')
| project id, name, type, location,
    addressPrefixes = properties.addressSpace.addressPrefixes,
    subnets = properties.subnets,
    frontendIPConfigurations = properties.frontendIPConfigurations,
    gatewayIPConfigurations = properties.gatewayIPConfigurations,
    ipConfigurations = properties.ipConfigurations,
    virtualMachineId = properties.virtualMachine.id,
    networkInterfaces = properties.networkProfile.networkInterfaces
```

Choose the projected properties for the resource types in each batch. The core projections above were used successfully; additional properties below are collection candidates whose availability and current ARM schema must be verified. Missing properties never become zero/empty match values by default.

| Declared section | Resource types and additional property candidates |
|---|---|
| Core | `virtualNetworks`, `networkInterfaces`, `loadBalancers`, `applicationGateways`, `Microsoft.Compute/virtualMachines`; IP-config ownership and subnet references |
| Public gateway/LB | `applicationGateways`/`loadBalancers`, `publicIPAddresses`; `frontendIPConfigurations`, `backendAddressPools`, routing rules/listeners, `ipAddress`, `publicIPAllocationMethod` |
| VPN | `virtualNetworkGateways`, `localNetworkGateways`, `connections`, referenced `publicIPAddresses`; `gatewayIpAddress`, `localNetworkAddressSpace`, `ipConfigurations`, gateway/connection IDs, `natRules`, `ingressNatRules`, `egressNatRules`; consult current schema for NAT mapping properties |
| Outbound | `virtualNetworks`, `natGateways`, `loadBalancers`, `publicIPAddresses`, `publicIPPrefixes`, `routeTables`, relevant firewalls/NVAs; subnet associations, `publicIpAddresses`, `publicIpPrefixes`, `ipAddress`, `ipPrefix`, `outboundRules`, `routes` |
| Populated CDN/other | Discover the declared provider/resource type and properties; do not assume one CDN model or invent unsupported fields |

Except for VM and discovered provider types, the resource types above are under `Microsoft.Network`. Project only relevant properties; never fetch whole VM/connection payloads or secret-bearing settings just for convenience.

## Completeness and errors

- Decode the MCP text/structured envelope, then each applicable array/object that arrives as serialized JSON. Keep full arrays and flatten locally. Preserve missing fields distinctly from explicitly empty values.
- Cross-service ARG has a 1,000-record ceiling. Use disjoint exact-ID batches (for example 50-100 IDs), not an arbitrarily large `limit`, and verify the complete ID union against inventory. For a single resource with unusually large nested arrays, inspect provider limits/current schemas before declaring it complete.
- Avoid server-side `mv-expand` unless needed. Its default expansion can exceed the cross-service limit; specify `limit 2000` explicitly and prove the expected expansion count, or project the array and flatten locally.
- Inspect both error flags and returned status/message. A tool can return HTTP 200 and `isError=false` while reporting partial query failure. Do not use its empty/partial rows as evidence of absence. Retry a corrected query once for a known syntax/limit issue, or use a supported direct read; otherwise mark affected paths unverified.
- Handle native inventory pagination when exposed; check Resource Graph `skipToken`/truncation for direct queries. Do not claim completeness until the relevant inventory IDs are accounted for without unexplained duplicates or parsing failures.
- Resolve references by actual IDs. If a dependency is outside the authorized group/scope, ask for its scope or report it unverified; do not silently widen the audit.
- Do not print/store entire raw exception strings. Upstream errors may embed temporary tokens or credential-bearing URLs. Extract safe status, short error code/reason, and correlation ID only.
- Record collection time and provenance. This is control-plane configuration evidence, not validation of guest OS IPs, SQL runtime, DNS reachability, packet flow, external firewall state or observed egress. Re-read affected values before selected fixes.

## Primary references

- [Azure Monitor cross-service ARG queries](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/azure-monitor-data-explorer-proxy)
- [Resource-context log queries](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/api/azure-resource-queries)
- [ARM MCP multi-tenant limitation](https://github.com/Azure/Azure-Resource-Manager-MCP/blob/main/docs/FAQ.md#can-i-use-this-with-multiple-azure-tenants)

These references explain the mechanisms and limits. The successful resource-context call in this environment is the evidence for using it without first requiring a workspace; do not generalize that every resource/context will work.
