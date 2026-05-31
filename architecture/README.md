# Architecture Docs

Use this folder for cross-service architecture and durable engineering lessons.
This is reference material; implementation law still lives in `.ai-playbooks/`.
When a review uncovers a repeatable mental model, source-of-truth boundary, or
future corpus-learning note, capture it here instead of scattering architecture
notes through service repo roots.

## Read First

1. [Platform Architecture](./OMINSIGHTS_PLATFORM_ARCHITECTURE.md)
2. [Lessons Learned](./LESSONS_LEARNED.md)

## Contents

| File | Use |
|---|---|
| [OMINSIGHTS_PLATFORM_ARCHITECTURE.md](./OMINSIGHTS_PLATFORM_ARCHITECTURE.md) | Cross-service product and runtime overview. |
| [LESSONS_LEARNED.md](./LESSONS_LEARNED.md) | Durable engineering lessons extracted from implementation and QA. |
| [SHARED_LAYER_AUDIT.md](./SHARED_LAYER_AUDIT.md) | Shared package boundary audit. |
| [SHELL_VS_VERTICAL_CLASSIFICATION_AUDIT.md](./SHELL_VS_VERTICAL_CLASSIFICATION_AUDIT.md) | Shell versus vertical ownership classification. |

CE/MCP runtime diagrams belong in [ce-mcp](../ce-mcp/README.md). QA lessons and
integration-test design inputs belong in [qa](../qa/README.md).
