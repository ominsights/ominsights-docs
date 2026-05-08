# OmInsights Repository Map

| Repo | Purpose | Local Port | Depends On |
|------|---------|------------|------------|
| `ominsights-shared` | Shared Python package for logging, exceptions, adapters, config, models, and utility contracts | - | AWS CodeArtifact |
| `om-insights-business-service` | Auth, business CRUD, documents, KB, billing, tool control plane, and query proxy | 8005 | `ominsights-shared`, MongoDB, Redis, CE, MCP, FP trigger path |
| `om-insights-context-engine` | AI orchestration, prompt assembly, memory, KB application, cache, grounding, and MCP calls | 8000 | `ominsights-shared`, MongoDB, Redis, MCP, BS internal APIs |
| `om-insights-mcp-servers` | Tool registry, native/template execution, document search, and tool execution logs | 8001 | `ominsights-shared`, MongoDB, BS document/chunk data |
| `om-insights-file-processing` | Async document parsing, chunking, embeddings, reference writes, and status updates | 8002 local wrapper | `ominsights-shared`, MongoDB, S3 or local storage |
| `om-insights-admin-portal-ui` | Angular frontend for owner/admin workflows | 4200 | Business Service API |
| `om-insights-infra` | CDK base infrastructure, CodeArtifact, network, storage, messaging, edge, and observability | - | AWS account |
| `ominsights-docs` | Developer onboarding and repository map | - | GitHub org access |

## Runtime Boundary

```mermaid
flowchart LR
  UI["Admin Portal UI"] --> BS["Business Service"]
  BS --> CE["Context Engine"]
  CE --> MCP["MCP Server"]
  BS --> FP["File Processing"]
  FP --> Mongo["MongoDB document_chunks"]
  MCP --> Mongo
  Shared["ominsights-shared package"] -. pip install .-> BS
  Shared -. pip install .-> CE
  Shared -. pip install .-> MCP
  Shared -. pip install .-> FP
```

The UI never imports `ominsights-shared`. Python services install it from CodeArtifact.
