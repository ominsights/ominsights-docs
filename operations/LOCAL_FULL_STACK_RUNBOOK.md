# Local Full Stack Runbook

Status: Current local development guide
Last updated: 2026-05-29
Scope: Running multiple OmInsights services together on a developer machine

Run a single service when possible. Use this full-stack flow only when the task
crosses service boundaries.

## Startup Order

1. Start MongoDB and Redis, or confirm the configured external dev services.
2. Start MCP on `8001`.
3. Start Context Engine on `8000`.
4. Start Business Service on `8005`.
5. Start UI on `4200`.
6. Start File Processing only when testing document processing.

## Shared Env Alignment

These values must line up across services:

| Contract | Required Alignment |
|----------|--------------------|
| BS to CE auth | Business Service `CONTEXT_ENGINE_API_KEY` equals Context Engine `CE_API_KEY`. |
| Internal service auth | Business Service and Context Engine share `INTERNAL_SERVICE_API_KEY`. |
| CE to MCP URL | Context Engine `MCP_SERVER_URL` points to MCP `/mcp`, usually `http://localhost:8001/mcp`. |
| UI API target | UI points only to Business Service, usually `http://localhost:8005`. |
| Shared package | Python services install `ominsights-shared` from CodeArtifact unless explicitly testing local shared edits. |

Do not commit filled `.env` files.

## 1. Data Services

Use the project's configured external dev services or local MongoDB/Redis. If
running locally, start them before app services.

Validate that the Python service can read its local env:

```bash
cp .env.example .env
make verify
```

## 2. MCP Server

```bash
cd om-insights-mcp-servers
cp .env.example .env
make setup-codeartifact
make install
make verify
make run
```

Expected local port: `8001`

## 3. Context Engine

```bash
cd om-insights-context-engine
cp .env.example .env
make setup-codeartifact
make install
make verify
make run
```

Expected local port: `8000`

Key local value:

```text
MCP_SERVER_URL=http://localhost:8001/mcp
```

## 4. Business Service

```bash
cd om-insights-business-service
cp .env.example .env
make setup-codeartifact
make install
make verify
make run
```

Expected local port: `8005`

Business Service is the only API target the UI should call directly.

## 5. UI

```bash
cd om-insights-ui
npm ci
npm start
```

Expected local port: `4200`

Run the production build gate before PR:

```bash
npm run validate:ui-boundaries
npm run typecheck
CI=true npm run build -- --configuration=production
npm run validate:prod-build
```

## 6. File Processing

Start File Processing only for document-processing tasks.

```bash
cd om-insights-file-processing
cp .env.example .env
make setup-codeartifact
make install
make verify
make run
```

Expected local wrapper port: `8002`

## Stop Order

Stop UI first, then BS, CE, MCP, FP, and finally local MongoDB/Redis if you
started them for this session.

## Troubleshooting

| Symptom | Likely Fix |
|---------|------------|
| UI requests fail | Confirm BS is on `http://localhost:8005` and UI env points only to BS. |
| BS cannot call CE | Confirm `CONTEXT_ENGINE_API_KEY` equals CE `CE_API_KEY`. |
| CE cannot call MCP | Confirm MCP is running and `MCP_SERVER_URL` ends with `/mcp`. |
| Shared install fails | Run `make setup-codeartifact` again; CodeArtifact tokens expire. |
| Tests require external services | Prefer the service's unit or smoke command unless the task requires live integration. |
