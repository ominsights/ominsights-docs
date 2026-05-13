# OmInsights Documentation

## For Agents: What To Read When

| You're doing... | Read this FIRST | Then if needed |
|---|---|---|
| Any code change | `../AGENTS.md` | Service-specific playbook |
| UI work | `../.ai-playbooks/ui-playbook.md` | `../.ai-playbooks/ui-agnostic-shell-lld.md`, `../.ai-playbooks/ui-vertical-depth-lld.md` |
| Business Service work | `../.ai-playbooks/bs-playbook.md` | `../.ai-playbooks/bs-agnostic-core-lld.md`, `../.ai-playbooks/bs-vertical-depth-lld.md` |
| Context Engine / MCP work | `../.ai-playbooks/ce-mcp-playbook.md` | `../.kiro/steering/context-engine.md` |
| File Processing work | `../.ai-playbooks/fp-playbook.md` | `om-insights-file-processing/FILE_PROCESSING_CURRENT_STATE.md`, `om-insights-file-processing/FILE_PROCESSING_LOCAL_VS_PROD.md` |
| Cross-service feature | `platform/features/` | `platform/OMINSIGHTS_PLATFORM_ARCHITECTURE.md` |
| Production hardening | `platform/hardening/` | Environment map, security patterns, deployment runbooks |
| Understanding the product | `../.kiro/steering/product.md` | `platform/OMINSIGHTS_PLATFORM_ARCHITECTURE.md` |

## Do Not Read These For Implementation Guidance

- QA reports: historical evidence only.
- `platform/future/`: aspirational, not current runtime truth.
- Beta-execution runbooks: operations procedures, not code patterns.
- Historical or archived docs if reintroduced later: use only after checking current code and playbooks.

## Folder Structure

| Folder | Contains | Audience |
|---|---|---|
| `platform/` | Cross-service architecture, traces, audits, lessons | All agents |
| `platform/features/` | Feature contracts spanning repos | Agents building features |
| `platform/hardening/` | Production readiness, security, env maps, runbooks | Infra/deploy/hardening agents |
| `platform/qa/` | QA evidence and latest signoff templates | Humans reviewing test coverage |
| `om-insights-context-engine/` | CE architecture and test packs | CE/MCP agents |
| `om-insights-file-processing/` | FP current state and document flow | FP agents |
| `verticals/` | Vertical strategy docs | Vertical feature agents |

## Source Of Truth Hierarchy

1. `.ai-playbooks/` — implementation law. Code must match these.
2. `.kiro/steering/` — engineering standards. Code must follow these.
3. `ominsights-docs/platform/` — reference material. Useful context, not binding.
4. `ominsights-docs/platform/qa/` — historical evidence. Do not treat as current truth.

## Placement Rules

- Company, product, architecture, QA, hardening, and cross-service docs live here.
- Service repos keep only minimal runtime READMEs and code-adjacent docs that developers need while working in that repo.
- If a document becomes implementation law, promote the rule into `.ai-playbooks/` with an explicit changelog entry.
- If a document is stale and still valuable, rewrite or extract it. Do not leave stale docs beside current guidance.
