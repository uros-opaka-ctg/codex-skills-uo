# NonOSDisk fields and role conventions

Use this reference when mapping Azure disk names or creating a new block. Inspect current production examples, such as MAN and ARP, rather than treating this run's values as a template.

| Configuration field | Source |
|---|---|
| `name` | Logical alias from an existing disk-role convention |
| `size` | Azure `DiskSizeGB` (GiB) |
| `iops` | Azure `DiskIopsReadWrite` |
| `bandwidth` | Azure `DiskMBpsReadWrite` (MB/s) |
| `sku` | Azure `SkuName` |
| `mountpath` | Existing configuration, verified guest evidence or a user-approved template |

Do not force `PremiumV2_LRS`: preserve the actual disk SKU, including Ultra SSD when present. Resource names need not equal logical aliases; ownership and role mapping must agree.

## Established default mount conventions

These are preferred template conventions for this workflow, not observations of live guest volumes. Preserve existing environment-specific paths. Show the chosen paths in the diff. Ask if templates conflict or a resource cannot be assigned to a logical role.

| Logical alias | Template mount path |
|---|---|
| `instance` | `C:\DB` |
| `igp_log` | `C:\DB\Log\IGP` |
| `igp_data` | `C:\DB\Data\IGP` |
| `igp_dwh_log` | `C:\DB\Log\IGP_DWH` |
| `igp_dwh_data` | `C:\DB\Data\IGP_DWH` |
| `igp_archive_log` | `C:\DB\Log\IGP_ARCHIVE` |
| `igp_archive_data001` | `C:\DB\Data\IGP_ARCHIVE\Data001` |

For clearly separate archive data disks, the approved template pattern extends to `igp_archive_data002` / `Data002`, and so on. Label this as a proposed template mapping, not verified guest state. Generic disk numbering alone does not establish separate volumes or pooling/striping; ask if that distinction affects the mapping. Add no instance or other disk entry when Azure provides no corresponding disk.

Read-only deployment files may corroborate role aliases and mount intent. Their IOPS/bandwidth defaults are not live evidence and those files are outside the edit scope.

## Operational consumer

`Environment Type\iCore\iCore_DSCv4.ps1` can consume disk name, size and mount path when `ConfigurationData.IncludeNonOSDisk` is enabled; older DSC versions may behave differently. Do not enable or change this setting, or run DSC, as part of a configuration drift audit. Preserve the current configuration's consumer behavior.
