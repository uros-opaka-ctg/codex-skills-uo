# Compare every declared section

Build a coverage ledger before producing the final report. A useful row has `yaml_path`, `expected`, `actual`, `status`, and `evidence` (resource ID/property or a reason). Use distinct statuses for match, changed value, missing in Azure, missing in YAML, unverified, unspecified, descriptive metadata, and an explicit user exclusion. Extra-resource rows identify the resource ID even when no YAML path exists.

An equal candidate value is a verified match only when its resource identity, owner and field mapping are established. Value agreement with missing ownership or association evidence remains unverified; describe the agreement without promoting it to a completed check.

Normalize IPs and CIDRs semantically, including address sets and IPv6 when present. Normalize Azure names/IDs case insensitively. Preserve original YAML spelling when proposing edits. Resource naming conventions are discovery hints, not proof of identity.

## Core network

| YAML path | Azure evidence and comparison |
|---|---|
| `addressprefix` | Address-prefix set on the resolved VNet. Report additional live VNet prefixes too. |
| `subnetprefix.<role>` | Named subnet's full prefix set and owning VNet. Compare missing/extra environment subnets, overlaps and containment. |
| `ilbfrontendips.<role>` | Resolve the frontend and owner first; compare private IP, allocation method and subnet. Report additional private frontends of the resolved owner. |
| `virtualmachineips.<role>` scalar | Resolve the VM and attached NIC IDs; compare the primary private IP, static allocation and subnet. |
| `virtualmachineips.<role>.vm` | Primary NIC IP for that VM. |
| `virtualmachineips.<role>.agNN` | The VM's secondary SQL AG NIC IP configuration, not an ILB listener or guest/SQL runtime state. Compare IP, primary=false, allocation and subnet, using actual IP-config identity. |

Common iCore conventions:

- Environment prefix usually comes from `<prefix>_NetworkDefinition.yaml`, verified against resources.
- VNet: `<prefix>-vnet01`; ordinary subnet: `<prefix>-<role>-subnet`.
- Subnet aliases: `iappgwAPP` -> `iappgw-app`; `appgwAPP/BO/PP` -> `appgw-app/bo/pp`.
- VM: `<prefix>-<role>`; NIC often `<prefix>-<role>-nic`, but follow VM/NIC resource-ID links.
- ILB: `<prefix>-ilb`; frontend often `<prefix>-<role>-frontend`.
- AG IP-config names can be `sub1ag01ip`, `sub2ag02ip`, or another deployment-specific form. Match with structural and naming evidence; matching only an IP set can hide swapped aliases.
- Legacy `ilbfrontendips.iappgw` may identify the private frontend of `<prefix>-iappgw-app`. Compare its actual IP and report the owner mismatch. Do not claim the gateway is absent because it is not an ILB frontend.

Count expected/live/matched VMs and individual IPs separately. Include additional attached NICs/IP configurations and extra owned VMs. A VM missing from the audited resource group is not proof it is absent everywhere in Azure.

## Public load balancers and gateways

For `loadbalancers.public.<role>`, resolve `name` and `type` to an actual resource. Trace frontend public-IP resource IDs to their configured addresses. Verify declared `pool` against that owner's backend pools and its frontend/rule/listener/routing association where represented; merely finding a pool with the same name in the group is insufficient.

`purpose` is descriptive unless an explicit Azure tag/property mapping is supplied. Treat it as metadata, without inventing live evidence. If `type: k8s` refers to a Kubernetes Service, use a supported authorized Kubernetes read source or mark those fields unverified; ARM public-IP existence alone does not verify the Service.

## VPN

For `vpn.s2s`, discover the specific connection, virtual network gateway, local network gateway, referenced public IPs and NAT rules. Resolve `local`/`remote` perspective from connection/resource relationships and configuration comments before comparing endpoint IPs or address spaces.

- `gatewayip`: compare the correct endpoint: external gateway address versus Azure gateway public-IP references. Support multiple endpoint IPs without arbitrarily choosing one.
- `subnets`: compare the appropriate local-network-gateway prefixes, connected VNet prefixes, or other verified connection configuration. A declared prefix does not automatically refer to the main production VNet.
- `mapping`: verify the corresponding ingress/egress NAT rule and its internal/external address mappings, including its connection association. If the mapping belongs to an external firewall and no authorized read source exposes it, report it as unverified.
- `site`: descriptive metadata unless an explicit resource/tag mapping exists.

Empty strings/lists are unspecified unless the user explicitly defines them as an empty desired set. Do not compare them to invented zero values. Never collect VPN shared keys or other credentials for this audit.

## Outbound

For `outbound.publicip`, trace the applicable subnet egress path through configured NAT gateway, public IP/prefix references, LB outbound rules, effective UDR configuration, Azure Firewall/NVA or another explicitly identified gateway. Report multiple actual outbound addresses or an address prefix if that is the configured outcome.

An unassociated public IP elsewhere in the group is not proof of configured egress. Distinguish a configured egress address from an observed internet egress test; this skill does not run traffic tests by default. If routing or an external appliance prevents resolution, mark the path unverified rather than borrowing an unrelated IP.

## CDN and schema variants

`cdn: {}` and other empty/TBD objects contain no configuration assertions; show them as unspecified. They do not assert that no such Azure resources exist. For populated CDN sections, discover the relevant provider/resource schema and compare declared endpoints, origins, domains or other fields using their actual relationships.

Inspect all other populated paths, nested objects and list elements. Extend collection only as needed for the declared fields and authorized scope. Unsupported fields or unavailable evidence stay explicitly unverified, never silently ignored or counted as matching. Empty, duplicate-key, or malformed YAML needs a clear baseline error before reconciliation.

For extras, compare the counterpart resource set for each declared section, even if a particular role is absent from YAML. Shared or externally owned resources require evidence before being classified as environment drift. Do not audit unrelated resource types just because they share the group.
