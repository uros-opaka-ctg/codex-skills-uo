# codex-skills-uo

Central repository for personal Codex skills. Master files live in `.agents/skills/`; entries in `C:\Users\ouros\.agents\skills` are directory junctions to these folders so the skills are available across workspaces.

| Skill | Purpose |
|---|---|
| `new-icore-deployment-params` | BR0-based input and parameter generation in two passes |
| `sync-icore-production-disks` | Azure MCP production disk drift audits with per-environment diff approval |
| `sync-icore-network-definition` | Azure MCP audit of every declared network YAML section, then selected drift fixes |
| `sync-icore-dr-aks-params` | Azure MCP audit of all DR_AKS JSONC settings with reviewed environment parameter updates |

See [USAGE.md](USAGE.md) for copy-and-paste starter prompts and step-by-step usage.

Invoke a skill with `$skill-name`. Edit the master files here rather than creating separate personal copies. Move or copy complete skill folders, including bundled assets, references and scripts. Keep this table current when adding or removing skills.

The parameter-generation skill uses the separate `C:\GIT\ctg-infra-azure-bicep` checkout for current deployment templates and output. Those deployment files remain in their own repository.

Codex discovery guidance: https://learn.chatgpt.com/docs/build-skills
