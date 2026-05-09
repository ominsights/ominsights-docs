# Shared Layer Audit

| Field | Value |
|------|-------|
| Version | 1.0 |
| Last updated | 2026-05-08 |
| Status | Consolidated, published to AWS CodeArtifact, and default service gates verified |
| Audience | OmInsights agents and platform maintainers |
| Scope | `ominsights-shared/shared_layer/`, Business Service, Context Engine, MCP Server, File Processing |

## Summary

`ominsights-shared` has been reduced to cross-service Python runtime contracts plus package smoke metadata. Single-service File Processing adapters/protocols moved back to File Processing. CE-only cache contracts moved back to Context Engine. Dead shared modules were deleted. Services now declare a pinned private package dependency, `ominsights-shared==0.6.2`, and deployment packaging paths are wired to install from AWS CodeArtifact instead of copying `shared_layer/`. The standalone source repo is `https://github.com/ominsights/ominsights-shared`, and the `0.6.2` wheel and sdist are published in the `ominsights-python` CodeArtifact repository.

## Audit Evidence

The audit used live source code, not docs:

- `rg --files ominsights-shared/shared_layer -g '*.py'`
- AST/shared import scan across BS, CE, MCP, and FP
- duplicate utility scan for token helpers, MongoDB redaction, provider/environment helpers, and duplicated Pydantic contracts
- package/install reference scan across requirements, Dockerfiles, and Lambda package scripts
- shared contract tests under `ominsights-shared/tests/`

## Final Shared Surface

| Module | Public surface | Current consumers |
|--------|----------------|-------------------|
| `shared_layer.logging` | `StructuredLogger`, `LogContext`, `TRACE_ID_HEADER`, `log_operation`, `LoggingMiddleware`, `DevLoggingMiddleware`, `setup_request_context`, `SensitiveDataFilter` | BS, CE, MCP, FP |
| `shared_layer.exceptions` | `OmInsightsException`, `ErrorCode`, `ErrorCodeRegistry`, `CentralizedExceptionHandler`, `api_handler`, FastAPI registration helpers | BS, CE, MCP, FP |
| `shared_layer.adapters.mongodb_adapter` | `MongoDBAdapter` | BS, CE |
| `shared_layer.config` | `BaseConfigValidator` | CE, FP |
| `shared_layer.core_container` | `CoreContainer` with shared logger and `AWSClientProvider` | CE, FP |
| `shared_layer.model` | `MongoModel` | BS, MCP |
| `shared_layer.model.kb_contracts` | `StyleExtractionRequest`, `ResolvedKBContext`, KB artifact models | BS, CE |
| `shared_layer.utils` | `safe_mongodb_target`, environment/provider helpers, token estimators | BS, CE, MCP |
| `shared_layer.package_info` | package metadata and `ominsights-shared-info` smoke entry point | package/build verification |

The MongoDB repository base is private support code under `shared_layer.adapters._mongodb_repository`; services must use the public `MongoDBAdapter` surface and must not import adapter internals directly.

## Final Service Import Map

| Service | Direct import sites | Shared modules |
|---------|---------------------|----------------|
| Business Service | 85 | `shared_layer.logging`, `shared_layer.exceptions`, `shared_layer.adapters.mongodb_adapter`, `shared_layer.model`, `shared_layer.model.kb_contracts`, `shared_layer.utils` |
| Context Engine | 71 | `shared_layer.logging`, `shared_layer.exceptions`, `shared_layer.adapters.mongodb_adapter`, `shared_layer.config`, `shared_layer.core_container`, `shared_layer.model.kb_contracts`, `shared_layer.utils` |
| MCP Server | 24 | `shared_layer.logging`, `shared_layer.exceptions`, `shared_layer.model`, `shared_layer.utils` |
| File Processing | 24 | `shared_layer.logging`, `shared_layer.exceptions`, `shared_layer.config`, `shared_layer.core_container` |

## Move In Completed

| Shared API | Source locations replaced | Current consumers |
|------------|---------------------------|-------------------|
| `StyleExtractionRequest` | BS local KB request model, CE local style extraction model | BS, CE |
| `safe_mongodb_target` | BS MongoDB index setup script, MCP app startup logging | BS, MCP |
| `is_local_environment`, `env_flag_enabled`, `allow_local_provider_override` | CE and MCP provider override helpers | CE, MCP |
| `estimate_text_tokens`, `estimate_payload_tokens` | BS token utility, CE/MCP local estimate helpers | BS, CE, MCP |

Not moved:

- Generic config value resolver: variants differ in callable/default behavior; moving it now would change service semantics.
- Document chunk contract: BS and FP chunk models are not the same schema.
- Tool executor protocols: CE and MCP use the same name for different layer contracts.

## Move Out Completed

| Former shared code | New owner | Reason |
|--------------------|-----------|--------|
| `S3Adapter` | FP `file_processor.storage.s3_adapter` | FP-only runtime consumer |
| `BedrockEmbeddingAdapter` | FP `file_processor.processing.bedrock_adapter` | FP-only runtime consumer |
| `S3VectorsStore` | FP `file_processor.storage.s3_vectors_store` | FP-only runtime consumer |
| `VectorStoreProtocol` | FP `file_processor.core.vector_store_protocol` | FP-only runtime consumer |
| `BedRockRepository` | FP `file_processor.processing.bedrock_repository` | FP-only support class |
| `BaseCache`, `CacheEntry`, `CacheStatistics` | CE `context_engine.cache.core.base_cache` | CE-only runtime consumer |

## Delete Completed

Deleted from the active shared package:

- legacy exception paths: `error_handler.py`, `exception_handler.py`
- deprecated logging compatibility path: `logger.py`, `string_util.py`
- DynamoDB-only model/repository/adapter and generic `Response`
- AOSS adapter/repository
- SSM adapter
- unused AWS auth/EFS utilities
- unused shared `RedisCache`
- eager AWS adapter package exports that kept unused adapters alive
- empty `shared_layer/cache`, `shared_layer/aws`, and public `shared_layer/repository` package structure

## Contract Tests

Contract tests now live under `ominsights-shared/tests/`:

| Test file | Covers |
|-----------|--------|
| `test_logging_contract.py` | logging facade, context, redaction, decorators, middleware |
| `test_exceptions_contract.py` | exception base, registry, route handler, FastAPI registration |
| `test_mongodb_adapter_contract.py` | MongoDB adapter method signatures and fake collection behavior |
| `test_config_contract.py` | `BaseConfigValidator` required/default/range behavior |
| `test_core_container_contract.py` | shared DI provider names and cold import behavior |
| `test_model_contract.py` | `MongoModel` Mongo `_id` conversion |
| `test_kb_contracts.py` | BS/CE KB request/context contract shape |
| `test_utils_contract.py` | environment, MongoDB redaction, and token helpers |
| `test_package_info_contract.py` | package smoke metadata |

Latest shared result: `33 passed`.

## Packaging Result

Registry choice: AWS CodeArtifact.

Added or updated:

- `ominsights-shared/pyproject.toml` version `0.6.2` with focused runtime dependencies and the `ominsights-shared-info` entry point.
- `ominsights-shared/scripts/publish_codeartifact.sh`
- `ominsights-shared/scripts/codeartifact_pip_index_url.sh`
- `ominsights-shared/.github/workflows/publish-codeartifact.yml`
- `om-insights-infra/stacks/package_registry_stack.py`
- standalone GitHub repo `ominsights/ominsights-shared`
- service `requirements.txt` files pinned to `ominsights-shared==0.6.2`
- CE, MCP, and FP Dockerfiles install the pinned package from registry with Docker BuildKit secret support
- BS and FP Lambda zip package scripts install from registry and run packaged import smoke checks
- `.kiro/steering/shared-layer.md` rewritten to current runtime truth
- GitHub Actions publish workflow wired to the AWS OIDC publish role `arn:aws:iam::119623945317:role/ominsights-shared-publish-prod`

Registry result:

- CDK bootstrap completed for account `119623945317` in `ap-south-1`.
- `OmInsightsPackageRegistry-prod` deployed with CodeArtifact domain `ominsights` and PyPI repository `ominsights-python`.
- `OmInsightsPackageRegistry-prod` also manages the GitHub Actions OIDC provider and scoped shared-layer publish role.
- `ominsights-shared==0.6.2` published to CodeArtifact as both wheel and sdist.
- `aws codeartifact list-package-versions` reports `0.6.2` as `Published`.
- GitHub Actions run `25584377924` passed from `ominsights/ominsights-shared` after correcting the PyPI package ARN in the publish role to include CodeArtifact's empty namespace segment: `pypi//ominsights-shared`.

Cold package smoke result: built `ominsights_shared-0.6.2` wheel/sdist, installed the local wheel into a clean virtualenv, then installed `ominsights-shared==0.6.2` from the CodeArtifact pip index into another clean virtualenv. Both smokes imported `shared_layer.logging` and `shared_layer.utils`, verified package metadata reported `0.6.2`, and verified `safe_mongodb_target` redaction.

Docker registry smoke result: built the MCP Docker image with BuildKit secret `pip_index_url` and `OMINSIGHTS_SHARED_VERSION=0.6.2`. The build downloaded `ominsights_shared-0.6.2-py3-none-any.whl` from CodeArtifact and installed `ominsights-shared-0.6.2`. A container import smoke then verified package metadata and MongoDB redaction from the packaged install.

## Verification Snapshot

| Area | Result |
|------|--------|
| Shared contracts | `33 passed` |
| Shared package build | wheel and sdist built |
| Twine distribution check | passed |
| Wheel cold-install smoke | passed |
| CodeArtifact stack deploy | passed after CDK bootstrap |
| GitHub OIDC publish role deploy | passed; role ARN stored in SSM and workflow |
| Standalone shared repo | `https://github.com/ominsights/ominsights-shared` created and pushed |
| CodeArtifact publish | `ominsights-shared==0.6.2` published from GitHub Actions run `25584377924` |
| CodeArtifact cold-install smoke | passed from private pip index |
| MCP Docker registry-install smoke | passed; image build downloaded and installed the `0.6.2` wheel from CodeArtifact |
| MCP container import smoke | passed from packaged install inside the built image |
| CDK Python synth smoke | passed for base infra, CE, and FP apps; Node 20 EOL warning emitted by JSII |
| CE tests | `.venv/bin/python -m pytest`: `138 passed, 4 warnings` after consolidation |
| MCP tests | `50 passed` after consolidation |
| FP tests | `24 passed` after consolidation |
| BS focused compile/import smoke | passed |
| BS app verify | `make verify` passed, app loaded with 130 routes |
| BS default suite | `make test` passed: `206 passed, 70 skipped`; skipped suites are explicit BS-019 legacy `/v1/business` quarantine |
| UI build | passed with existing SCSS budget warnings |

## Remaining Operational Work

CodeArtifact registry setup and first publish are complete. Remaining operational items:

- ensure deployment environments provide `PIP_INDEX_URL_SECRET_FILE` for Docker/CDK image builds; the local MCP BuildKit smoke has proven the registry install path
- migrate or delete the BS-019 quarantined legacy `/v1/business` API suites when there is appetite for a focused current-route test refresh
