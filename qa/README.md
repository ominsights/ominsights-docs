# QA Notes

This folder is intentionally lean. Historical CP reports, raw screenshots,
provider JSON dumps, and one-off release claims were removed from active docs
because they were useful evidence at the time, not current runtime truth.

Current files:

- `INTEGRATION_TEST_DESIGN_LESSONS.md`: high-value lessons to use when designing
  the next integration-test layer.

Rules for future QA docs:

- Keep current truth separate from historical evidence.
- Do not commit raw browser screenshots, provider dumps, large logs, or run
  artifacts.
- Do not preserve old checkpoint labels as product law.
- Add one concise report per release or test-design phase, then fold durable
  lessons into the relevant playbook or this folder.
