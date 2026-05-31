# OmInsights Documentation

This repo is organized by ownership so an agent can choose a folder by the work
area first, then open only the narrow docs needed for that task.

## For Agents: What To Read When

| You're doing... | Read this FIRST | Then if needed |
|---|---|---|
| Any code change | `../AGENTS.md` | Service-specific playbook |
| UI work | `../.ai-playbooks/ui-playbook.md` | `../.ai-playbooks/ui-agnostic-shell-lld.md`, `../.ai-playbooks/ui-vertical-depth-lld.md` |
| Business Service work | `../.ai-playbooks/bs-playbook.md` | `../.ai-playbooks/bs-agnostic-core-lld.md`, `../.ai-playbooks/bs-vertical-depth-lld.md` |
| Context Engine / MCP work | `../.ai-playbooks/ce-mcp-playbook.md` | `ce-mcp/README.md`, `../.kiro/steering/context-engine.md` |
| File/document processing work | `../.ai-playbooks/fp-playbook.md` | `document-processing/README.md` |
| Cross-service architecture | `architecture/README.md` | `architecture/OMINSIGHTS_PLATFORM_ARCHITECTURE.md` |
| Cross-service platform feature | `platform/features/` | Matching feature folder |
| Production hardening | `operations/README.md` | Environment map, security patterns, deployment runbooks |
| QA and integration-test design lessons | `qa/README.md` | `qa/INTEGRATION_TEST_DESIGN_LESSONS.md` |
| Company/founder setup | `company/README.md` | `company/beta/README.md` |
| Understanding the product | `../.kiro/steering/product.md` | `architecture/OMINSIGHTS_PLATFORM_ARCHITECTURE.md`, `verticals/` |

## Do Not Read These For Implementation Guidance

- QA reports: historical evidence only.
- `future/`: aspirational, not current runtime truth.
- Company beta runbooks: operations procedures, not code patterns.
- `*/archive/`: historical audits only.

## Folder Structure

| Folder | Contains | Audience |
|---|---|---|
| `architecture/` | Cross-service architecture, audits, lessons | All agents |
| `ce-mcp/` | Context Engine, MCP, custom tools, evidence planning, runtime traces, test packs | CE/MCP agents |
| `company/` | Founder/company/beta/payment setup docs | Founder ops and company setup agents |
| `document-processing/` | Upload, parsing, chunking, provider alignment, production readiness | FP/document agents |
| `features/` | Product features not owned by one service | Feature agents |
| `future/` | Aspirational designs not current runtime truth | Planning only |
| `operations/` | Production hardening, secrets, security, release gates | Infra/deploy/hardening agents |
| `platform/` | Cross-service platform feature contracts and platform-owned architecture | Feature and architecture agents |
| `qa/` | Lean QA lessons and integration-test design inputs | QA/release reviewers |
| `ui/` | UI-specific readiness docs | UI/mobile agents |
| `verticals/` | Vertical strategy and domain product docs | Vertical feature agents |

## Source Of Truth Hierarchy

1. `.ai-playbooks/`: implementation law. Code must match these.
2. `.kiro/steering/`: engineering standards. Code must follow these.
3. `ominsights-docs/architecture/`, `ce-mcp/`, `document-processing/`, `features/`, `operations/`, and `verticals/`: reference material. Useful context, not binding unless promoted.
4. `ominsights-docs/qa/`: concise QA lessons. Historical raw evidence is not current truth.
5. `ominsights-docs/future/` and `*/archive/`: planning or historical context only.

## Placement Rules

- CE/MCP docs live in `ce-mcp/`; integration-test lessons live in `qa/INTEGRATION_TEST_DESIGN_LESSONS.md`.
- Do not add raw QA evidence beside architecture or feature docs. Fold durable lessons into `qa/` or the owning reference doc.
- Company, founder, incorporation, domain, email, beta, and payment-admin docs live in `company/`.
- Production hardening, environment, secrets, and security docs live in `operations/`.
- Cross-service platform feature docs live in `platform/features/<feature>/` unless a domain folder already owns that area.
- Legacy feature docs under `features/` should be read as historical/current reference by folder, not the default placement for new cross-service platform contracts.
- Service repos keep only minimal runtime READMEs and code-adjacent docs that developers need while working in that repo.
- If a document becomes implementation law, promote the rule into `.ai-playbooks/` with an explicit changelog entry.
- If a document is stale and still valuable, rewrite or extract it. Do not leave stale docs beside current guidance.
