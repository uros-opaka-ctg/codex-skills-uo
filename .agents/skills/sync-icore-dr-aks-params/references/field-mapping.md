# JSONC fields and live evidence

Read this during every audit alongside the current files. Paths below are relative to `parameters.aks.value`; ARM property casing may differ in SDK/MCP output. Normalize the response shape without confusing absent properties with explicit null/empty values.

| JSONC path | Evidence and comparison |
|---|---|
| `ExstRgName` | Existing resource/dependency group used by `1_dr_deploy_aks.bicep` for ACR and Key Vault. Compare with the selected source cluster's resource-group segment, but confirm any difference: the source cluster group need not be the dependency group. Verify referenced ACR/KV identities before proposing a replacement. |
| `envname` | Naming base used for the target cluster, ACR, KV and DNS prefix. Check against the source identity and referenced resources. Do not equate it with the complete cluster name or strip a suffix without evidence. A different DR naming base needs a user decision. |
| `location` | Cluster resource `location`, not the containing resource group's location. Compare canonical ARM region identifiers, resolving display names from authoritative region information. Report whitespace/display-name issues separately and show any proposed canonicalization. Confirm a deliberately different DR region before copying the source location. |
| `kubernetesVersion` | Read `properties.kubernetesVersion` and `properties.currentKubernetesVersion`, plus every selected pool's `orchestratorVersion` and `currentOrchestratorVersion`. Use the observed running version for a proposed snapshot, retaining the configured-versus-running distinction. If running version is unavailable, label configured-version evidence explicitly. The current module applies this single value to the control plane and both pools: version skew or an active upgrade requires a decision, not an arbitrary version. Do not choose the newest available version or start an upgrade. |
| `systemPool.count`, `userPool.count` | Selected pool `properties.count` (or its cluster agent-pool profile). This is an observed count; autoscaling can change it. Report separately from desired limits and ask before adopting a transient count as the DR starting count. Zero is possible for a User pool; a System pool requires nodes. |
| `systemPool.minCount`, `userPool.minCount` | Pool `minCount` together with `enableAutoScaling`. The current module enables autoscaling. Missing/inapplicable limits on a non-autoscaled source are an unresolved design choice. |
| `systemPool.maxCount`, `userPool.maxCount` | Pool `maxCount`, with the same autoscaling rule. Validate `minCount <= maxCount` and a proposed starting count within limits when used by the target. |
| `systemPool.vmSize`, `userPool.vmSize` | Pool `vmSize`. Do not substitute a VMSS SKU guess when direct pool evidence exists. |
| `systemPool.osDiskSizeGB`, `userPool.osDiskSizeGB` | Pool `osDiskSizeGB`. Missing or provider-default zero is not proof of a physical disk size. Flag an incompatible source `osDiskType` because the current module fixes `Managed`. |
| `systemPool.maxPods`, `userPool.maxPods` | Pool `maxPods`. Retain integer types. |
| `systemPool.zones`, `userPool.zones` | Pool `availabilityZones`; compare as a set, retaining existing order when semantically equal. Explicitly zoneless and unavailable evidence differ. Do not invent zones for a different DR region. |
| `userPool.nodeLabels` | Pool `nodeLabels` as a key/value map. Compare configured labels, not dynamic node labels obtained from Kubernetes or agent-generated system labels. Report added/removed keys. |
| `aksapisettings.enablePrivateCluster` | Cluster `properties.apiServerAccessProfile.enablePrivateCluster`. Treat omitted values as unknown unless current API semantics prove the default. |
| `aksapisettings.authorizedIPRanges` | `properties.apiServerAccessProfile.authorizedIPRanges`; compare CIDRs semantically as a set, preserving order for unchanged entries. Check the effect of a private cluster before copying settings. |
| `network.podCidr` | `properties.networkProfile.podCidr` and `podCidrs`. Report incompatible networking or multiple address families rather than choosing an arbitrary entry. |
| `network.serviceCidr` | `properties.networkProfile.serviceCidr` and `serviceCidrs`, with the same scalar-versus-list rule. |
| `network.dnsServiceIP` | `properties.networkProfile.dnsServiceIP`; check membership in the proposed service CIDR. |
| `network.outboundType` | `properties.networkProfile.outboundType`. Flag compatibility with target networking; do not copy extra NAT or outbound resources implicitly. |
| `authorization.aksadmingroupid` | Azure RBAC Group principal assigned the role consumed by the current authorization module at the live cluster scope. Resolve as described below. |
| `authorization.aksrogroupid` | Present in SYS at initial creation of this skill; the current authorization module does not consume it. Mark unused and investigate only with a confirmed role/binding meaning. Do not remove it or add it to other environments automatically. |
| `nsg.name` | Actual NSG resource name proven through node-pool networking/VMSS NIC configuration, subnet or NIC associations in the cluster's real `nodeResourceGroup`. The name or presence of an `aks-agentpool-*` resource alone is insufficient. Report multiple distinct NSGs and ask which target is intended. |

`$schema` and `contentVersion` are local ARM parameter-document metadata, not AKS properties. Validate their structure locally; do not replace them with cluster values. Cover any additional parameter fields discovered in the current file rather than limiting the audit to this table.

## Authorization and NSG decisions

- The initial `modules/aks_authorization.bicep` assigns **Azure Kubernetes Service RBAC Cluster Admin**, role ID `b1ff04bb-8a4e-4dc4-8eb5-8693973ce19b`, to `aksadmingroupid` at cluster scope. Verify this against the current module. Match Group principal, role definition ID and assignment scope; retain the configured ID if it is one of several valid groups. Ask before selecting among candidates or replacing a missing assignment. `aadProfile.adminGroupObjectIDs` represents a different mechanism and is not an interchangeable source.
- Collect assignments at the cluster scope. If explaining effective inherited access is necessary, query the relevant parent scopes too and filter for assignments that actually apply to the cluster; the MCP role listing omits inherited assignments. Inherited access does not prove which group should receive the explicit cluster-level assignment in this template. Management-group inheritance may remain unverified if outside the supplied scope.
- At initial inspection, `modules/aks.bicep` creates `${aks.envname}-aks02`, while `2_dr_deploy_aks_nsg_rules.bicep` derives `MC_${aks.ExstRgName}_${aks.envname}-aks01_${aks.location}`. Re-read both. The real `nodeResourceGroup` is authoritative evidence; the derived name is not discovery. Flag a mismatch and ask which source/recovered cluster's NSG belongs in the file. Do not silently fix the Bicep or mix one cluster's NSG name with another cluster's derived group.

## Representation limits

The current JSONC describes one System and one User pool and scalar IPv4 CIDRs. The current module fixes additional choices such as autoscaling, Azure RBAC and Azure CNI Overlay/Cilium. Multiple same-mode pools, dual-stack CIDRs or incompatible source networking may require a separate template change. Report that limitation while continuing independent comparisons; do not describe the parameter-only patch as a complete clone.

Compare numbers and booleans by type, CIDRs/IPs by normalized meaning, unordered arrays as sets, and label maps without key-order sensitivity. Keep actual file text in the preview; normalization for comparison does not authorize formatting changes. Unknown, unsupported and intentionally different values must remain distinguishable from matches.

## Primary API references

- [Managed cluster GET and property definitions](https://learn.microsoft.com/en-us/rest/api/aks/managed-clusters/get?view=rest-aks-2025-01-01)
- [AKS Microsoft Entra authorization and Azure RBAC](https://learn.microsoft.com/en-us/azure/aks/entra-id-authorization)

Verify current provider schemas when an unfamiliar value or API difference affects the comparison. Deployment-region availability requires a separate check if requested; observing a source configuration does not prove a DR deployment will succeed.
