# OmInsights QA Evidence

Historical QA reports were consolidated on 2026-05-09. Keep date-stamped QA
evidence here and extract durable lessons into
`../architecture/LESSONS_LEARNED.md` or the relevant playbook.

## Current Reference

| Report | Use |
|---|---|
| [release/MERGE_TO_MAIN_REPORT_2026_05_08.md](./release/MERGE_TO_MAIN_REPORT_2026_05_08.md) | Merge-to-main signoff template and production-readiness evidence format. |
| [legal/QA_WORK_23_LEGAL_OBLIGATION_EXTRACTION_GOLDEN_PATH_2026_05_12.md](./legal/QA_WORK_23_LEGAL_OBLIGATION_EXTRACTION_GOLDEN_PATH_2026_05_12.md) | Legal Phase 2 extraction browser/test evidence and remaining production prerequisites. |
| [legal/AP_TELANGANA_CNR_QA_SEED_REGISTER_2026_05_28.md](./legal/AP_TELANGANA_CNR_QA_SEED_REGISTER_2026_05_28.md) | AP/Telangana public CNR seed register for future Legal provider-import QA expansion. |
| [document-processing/QA_WORK_24_DOCUMENT_PROCESSING_LIVE_E2E_2026_05_12.md](./document-processing/QA_WORK_24_DOCUMENT_PROCESSING_LIVE_E2E_2026_05_12.md) | File Processing live local upload/process/chunk/delete evidence, production-class bug fixes, and remaining PoA infra gates. |
| [ce-mcp/QA_WORK_27_CE_MCP_CP6_QUERY_MATRIX_READINESS_REVIEW_2026_05_20.md](./ce-mcp/QA_WORK_27_CE_MCP_CP6_QUERY_MATRIX_READINESS_REVIEW_2026_05_20.md) | Latest CE/MCP CP6 query matrix readiness review. |

## Areas

| Folder | Contains |
|---|---|
| [ce-mcp/](./ce-mcp/) | CE/MCP checkpoint and query-matrix evidence. |
| [document-processing/](./document-processing/) | Document processing live E2E evidence. |
| [legal/](./legal/) | Legal vertical E2E, browser, and provider evidence. |
| [release/](./release/) | Merge and pre-release signoff reports. |

## Rules

- New QA evidence may be added under `qa/<area>/` with date-stamped filenames when it supports a release decision.
- Do not keep long-lived piles of screenshots or one-off QA transcripts here.
- If a QA report discovers a durable engineering rule, extract it into `architecture/LESSONS_LEARNED.md` or the appropriate `.ai-playbooks/` file.
- Treat QA reports as historical evidence, not current implementation law.
