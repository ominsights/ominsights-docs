# Shared Package Release Playbook

Status: Current shared-layer release flow
Last updated: 2026-05-29
Current package: `ominsights-shared==0.6.7`

The shared package is the stable Python contract used by Business Service,
Context Engine, MCP Server, and File Processing. It should contain only code used
by two or more services.

## Release Rules

- Do not add service-specific business rules to shared.
- Do not publish without contract tests passing.
- Do not update a service pin without running that service's verification.
- Do not use local editable installs as proof that a packaged install works.

## 1. Change Shared

```bash
cd ominsights-shared
python -m pytest tests -q
```

If the public API changes, update or add contract tests under `tests/` before
publishing.

## 2. Bump Version

Update the version in `pyproject.toml`.

Use normal semver discipline:

- Patch for backward-compatible fixes.
- Minor for backward-compatible API additions.
- Major only when downstream service changes are coordinated.

## 3. Publish

The GitHub Actions publish workflow in `ominsights-shared` is the package-publish
authority. It tests, builds, runs `twine check`, and publishes to CodeArtifact
through the OIDC publish role
`arn:aws:iam::119623945317:role/ominsights-shared-publish-prod`.

Manual local publish should be reserved for emergency founder-controlled
recovery.

## 4. Verify CodeArtifact

```bash
aws codeartifact list-package-versions \
  --domain ominsights \
  --domain-owner 119623945317 \
  --repository ominsights-python \
  --format pypi \
  --package ominsights-shared \
  --region ap-south-1
```

Cold install smoke:

```bash
python -m venv /tmp/ominsights-shared-smoke
/tmp/ominsights-shared-smoke/bin/python -m pip install --upgrade pip
/tmp/ominsights-shared-smoke/bin/python -m pip install ominsights-shared==0.6.7
/tmp/ominsights-shared-smoke/bin/python -c "import shared_layer; print('shared import ok')"
```

Use the new version number in the smoke command after each release.

## 5. Update Service Pins

Update each importing service that should consume the release:

- `om-insights-business-service`
- `om-insights-context-engine`
- `om-insights-mcp-servers`
- `om-insights-file-processing`

Then run:

```bash
make install
make verify
make test
```

For Context Engine, `make install` intentionally uses packaged dependencies.
Use `make install-local-shared` only while actively editing shared locally.

## 6. Downstream CI

Open service PRs with the updated pins. All relevant service CI must pass before
manual merge.

Because branch protection is currently blocked by the GitHub plan for private
repos, the founder manually checks the CI result and PR template until the paid
plan or real-org migration trigger is reached.

## 7. Rollback

If a shared release breaks a downstream service:

1. Revert the service pin to the previous known-good version.
2. Run `make install`, `make verify`, and `make test`.
3. Open a small PR for the rollback.
4. Fix shared in a new patch release.

Do not delete package versions from CodeArtifact as the first response. Reverting
service pins is safer and leaves an audit trail.
