# Context Engine Runtime Architecture

Current-state Context Engine runtime map, placed beside `LIVE_QUERY_PIPELINE_TRACE.md`.
These diagrams cover routing, recipes, steps, pre-LLM profiles, evidence planning, MCP execution, LLM usage, caches, DI, and degradation.
Implemented names are used; planned-only ideas are omitted.

## 1. Entry, Cache Selection, And Recipes

```mermaid
flowchart TD
  UX["Product UX or internal caller"] --> BS["Business Service<br/>auth, tenant, tier, trusted scope enrichment"]
  BS --> QR["POST /v1/context-engine"]
  BS --> ER["POST /v1/context-engine/extract"]
  BS --> StyleRoute["POST /v1/context-engine/extract-style<br/>style extraction support endpoint"]
  BS --> SummaryRoute["GET /v1/context-engine/session/{session_id}/summary<br/>session checkpoint summary"]
  Ops["Ops or service caller"] --> CacheDelete["DELETE /v1/context-engine/cache/{business_id}"]
  Ops --> CacheStats["GET /v1/context-engine/cache/stats"]
  Browser["Browser preflight"] --> Options["OPTIONS /v1/context-engine<br/>admission exempt"]

  QR --> AdmissionQ["Admission middleware<br/>bounded concurrent CE request gate"]
  ER --> AdmissionE["Admission middleware<br/>same protected path gate"]
  AdmissionQ --> QueryIdentity["Route identity guard<br/>requires concrete business_id + user_id"]
  AdmissionE --> ExtractIdentity["Route identity guard<br/>requires concrete business_id + user_id"]

  QueryIdentity --> QH["process_conversational_query_request"]
  QH --> CI["CacheInterceptor<br/>Layer 2 response cache selector"]

  CI --> CacheGate{"Cache enabled, not skipped,<br/>and concrete session_id present?"}
  CacheGate -- "no: disabled, execution_policy.skip_cache,<br/>or missing session_id" --> CacheBypass["CACHE_BYPASSED or passthrough<br/>continue to conversational_query"]
  CacheGate -- "yes" --> Exact{"Tier 1 exact hit?"}
  Exact -- "yes" --> ExactReturn["Return cached InternalResponseBundle<br/>no RecipeRequestProcessor runs"]
  ExactReturn --> ExactHooks["cache_hit_served hooks<br/>background eval or analytics"]

  Exact -- "no" --> Semantic{"Tier 2 session semantic hit?<br/>enabled + request opt-in + eligible + payload valid"}
  Semantic -- "yes" --> SCP["RecipeRequestProcessor<br/>recipe=conversational_semantic_cache_continuation"]
  Semantic -- "no, disabled, miss, or invalid payload" --> CQP["RecipeRequestProcessor<br/>recipe=conversational_query"]

  ExtractIdentity --> BuildExtract["build_structured_extraction_request<br/>forwards filters and allowed_tools"]
  BuildExtract --> EH["process_structured_extraction_request"]
  EH --> SEP["RecipeRequestProcessor<br/>recipe=structured_extraction"]

  StyleRoute --> StyleExtractor["StyleExtractor<br/>LLM-based KB style suggestions<br/>failure returns entries=[]"]
  SummaryRoute --> AdmissionS["Admission middleware<br/>protected support read"]
  AdmissionS --> SummaryIdentity["Summary identity guard<br/>requires concrete business_id + user_id"]
  SummaryIdentity --> CheckpointRead["Read CE session_memory_checkpoints<br/>scoped by business_id + user_id + session_id<br/>failure returns empty summary"]
  CacheDelete --> CacheInvalidated["CacheInterceptor.invalidate_business"]
  CacheStats --> CacheStatsOut["CacheInterceptor.get_cache_stats"]
  Options --> Preflight["CORS preflight response<br/>no recipe"]
  StyleExtractor --> SupportResponse["Support endpoint response"]
  CheckpointRead --> SupportResponse
  CacheInvalidated --> SupportResponse
  CacheStatsOut --> SupportResponse
  Preflight --> SupportResponse

  CQP --> CQR["ConversationalQueryRecipe"]
  CQR --> CQPre["RunPreLLMProfileStep<br/>conversational_query_pre_llm"]
  CQPre --> CQLLM["LLMSynthesisStep"]
  CQLLM --> CQKB["KBRefinementStep<br/>conditional Pass 2"]
  CQKB --> CQG["AnswerGroundingStep"]
  CQG --> CQPost["PostLLMStep<br/>fire-and-forget"]
  CQPost --> CQPub["PublicResponseStep"]

  SCP --> SCR["ConversationalSemanticCacheContinuationRecipe"]
  SCR --> SCPre["RunPreLLMProfileStep<br/>conversational_semantic_cache_pre_llm"]
  SCPre --> SCLLM["LLMSynthesisStep"]
  SCLLM --> SCG["AnswerGroundingStep"]
  SCG --> SCPost["PostLLMStep<br/>fire-and-forget"]
  SCPost --> SCPub["PublicResponseStep"]

  SEP --> SER["StructuredExtractionRecipe"]
  SER --> SEPre["RunPreLLMProfileStep<br/>structured_extraction_pre_llm"]
  SEPre --> SEResp["StructuredResponseStep<br/>raw structured tool output"]

  CQPub --> Response["Response returned"]
  SCPub --> Response
  SEResp --> Response

  CI -. "cache read failure" .-> CacheBypass
  CacheBypass --> CQP
  AdmissionQ -. "over limit" .-> AdmissionReject["CE_ADMISSION_LIMIT_REACHED<br/>HTTP 503 + Retry-After"]
  AdmissionE -. "over limit" .-> AdmissionReject
  AdmissionS -. "over limit" .-> AdmissionReject
  QueryIdentity -. "missing identity" .-> IdentityReject["CE_IDENTITY_REQUIRED<br/>HTTP 400"]
  ExtractIdentity -. "missing identity" .-> IdentityReject
  SummaryIdentity -. "missing identity" .-> IdentityReject

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef cache fill:#e3f2fd,stroke:#1565c0,color:#082b4c;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class UX,BS,QR,ER,AdmissionQ,AdmissionE,AdmissionS,QueryIdentity,ExtractIdentity,SummaryIdentity,QH,BuildExtract,EH,CQP,SCP,SEP,CQR,SCR,SER,CQPre,SCPre,SEPre,CQG,SCG,CQPub,SCPub,SEResp,Response,SummaryRoute,CheckpointRead,CacheDelete,CacheStats,CacheInvalidated,CacheStatsOut,Options,Preflight,SupportResponse,Ops,Browser det;
  class CI,CacheGate,Exact,ExactReturn,Semantic cache;
  class CQLLM,CQKB,SCLLM,StyleRoute,StyleExtractor llm;
  class CQPost,SCPost,ExactHooks asyncStep;
  class CacheBypass,AdmissionReject,IdentityReject fail;
```

## 2. Universal Step Pool And Recipe-Owned Pre-LLM Profiles

```mermaid
flowchart TD
  subgraph Pool["Universal step pool: context_engine/pipeline/steps"]
    direction TB
    subgraph RunnerBoundary["Runner and boundary steps"]
      direction LR
      Runner["PipelineRunner<br/>validates StepContract order at construction<br/>honors should_run, timeout_ms, failure_policy<br/>records pipeline_step_latency_ms"]
      RunPre["RunPreLLMProfileStep<br/>delegates to named pre-LLM profile runner<br/>validates PreLLMProfileOutputContract"]
    end

    subgraph ResponseSteps["Response-stage atoms"]
      direction LR
      LLM["LLMSynthesisStep"]
      KBRef["KBRefinementStep"]
      Ground["AnswerGroundingStep"]
      Post["PostLLMStep"]
      Public["PublicResponseStep"]
      Structured["StructuredResponseStep"]
    end

    subgraph PreLLMAtoms["Pre-LLM atoms available to any recipe profile"]
      direction LR
      Needs["ContextNeedsStep"]
      Session["SessionMemoryLoadingStep"]
      KBLoad["KnowledgeBaseLoadingStep"]
      Cross["CrossSessionLoadingStep"]
      ContextGroup["ParallelStepGroup: context_loading<br/>recipe-owned concurrency wrapper"]
      PlanRefine["ContextPlanRefinementStep"]
      MCPAsm["MCPContextAssemblyStep"]
      ToolExec["ToolExecutionStep"]
      Prompt["PromptBuildStep"]
      ToolOnly["ToolResultPreLLMResultStep"]
      SemCtx["SemanticCacheContextStep"]
    end
  end

  Runner --> RunPre
  Runner --> LLM
  Runner --> KBRef
  Runner --> Ground
  Runner --> Post
  Runner --> Public
  Runner --> Structured
  RunPre -. "named profiles compose" .-> Needs
  RunPre -. "named profiles compose" .-> ContextGroup
  RunPre -. "named profiles compose" .-> PlanRefine
  RunPre -. "named profiles compose" .-> MCPAsm
  RunPre -. "named profiles compose" .-> ToolExec
  RunPre -. "named profiles compose" .-> Prompt
  RunPre -. "named profiles compose" .-> ToolOnly
  RunPre -. "named profiles compose" .-> SemCtx
  ContextGroup --> Session
  ContextGroup --> KBLoad
  ContextGroup --> Cross

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;

  class Runner,RunPre,Ground,Public,Structured,Needs,Session,KBLoad,Cross,ContextGroup,MCPAsm,Prompt,ToolOnly,SemCtx det;
  class LLM,KBRef,PlanRefine llm;
  class ToolExec mcp;
  class Post asyncStep;
```

```mermaid
flowchart LR
  subgraph CQRecipe["conversational_query recipe"]
    direction TB
    CQ0["RecipeRequestProcessor<br/>recipe=conversational_query"]
    CQ1["RunPreLLMProfileStep<br/>profile=conversational_query_pre_llm"]
    CQ2["LLMSynthesisStep"]
    CQ3["KBRefinementStep<br/>conditional Pass 2"]
    CQ4["AnswerGroundingStep"]
    CQ5["PostLLMStep<br/>fire-and-forget"]
    CQ6["PublicResponseStep"]
  end

  subgraph SCRecipe["conversational_semantic_cache_continuation recipe"]
    direction TB
    SC0["RecipeRequestProcessor<br/>recipe=conversational_semantic_cache_continuation"]
    SC1["RunPreLLMProfileStep<br/>profile=conversational_semantic_cache_pre_llm"]
    SC2["LLMSynthesisStep"]
    SC3["AnswerGroundingStep"]
    SC4["PostLLMStep<br/>fire-and-forget"]
    SC5["PublicResponseStep"]
  end

  subgraph SERecipe["structured_extraction recipe"]
    direction TB
    SE0["RecipeRequestProcessor<br/>recipe=structured_extraction"]
    SE1["RunPreLLMProfileStep<br/>profile=structured_extraction_pre_llm"]
    SE2["StructuredResponseStep<br/>tool-derived machine-readable response"]
  end

  CQ0 --> CQ1 --> CQ2 --> CQ3 --> CQ4 --> CQ5 --> CQ6
  SC0 --> SC1 --> SC2 --> SC3 --> SC4 --> SC5
  SE0 --> SE1 --> SE2

  CQ1 -. "uses universal pre-LLM atoms" .-> CQProfileRef["see conversational_query_pre_llm below"]
  SC1 -. "uses universal pre-LLM atoms" .-> SCProfileRef["see conversational_semantic_cache_pre_llm below"]
  SE1 -. "uses universal pre-LLM atoms" .-> SEProfileRef["see structured_extraction_pre_llm below"]

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;

  class CQ0,CQ1,CQ4,CQ6,SC0,SC1,SC3,SC5,SE0,SE1,SE2,CQProfileRef,SCProfileRef,SEProfileRef det;
  class CQ2,CQ3,SC2 llm;
  class CQ5,SC4 asyncStep;
```

```mermaid
flowchart TD
  subgraph CQProfile["conversational_query_pre_llm: full prompt-ready profile"]
    direction TB
    CQ1["ContextNeedsStep<br/>deterministic plan seed"]
    CQ2["ParallelStepGroup: context_loading<br/>enabled children run concurrently"]
    CQ2a["SessionMemoryLoadingStep<br/>current session memory"]
    CQ2b["KnowledgeBaseLoadingStep<br/>BS KB only when selected or needed"]
    CQ2c["CrossSessionLoadingStep<br/>only on explicit cross-session intent"]
    CQJoin["join context_loading results"]
    CQ3["ScopeContinuityStep<br/>deterministic scope ledger decision<br/>explicit, continued, switch_back, ambiguous, none"]
    CQ4["ContextPlanRefinementStep<br/>optional fast LLM rewrite<br/>LLM refinement skipped when active_tools is set"]
    CQ5["MCPContextAssemblyStep"]
    CQ6["ToolExecutionStep"]
    CQ7["PromptBuildStep"]
    CQDone["PreLLMResult<br/>final_messages, mcp_context, tool_result, langchain_memory"]
  end

  subgraph SEProfile["structured_extraction_pre_llm: lean tool-result profile"]
    direction TB
    SE1["ContextNeedsStep"]
    SE2["MCPContextAssemblyStep"]
    SE3["ToolExecutionStep"]
    SE4["ToolResultPreLLMResultStep<br/>no prompt build, no synthesis, no chat memory requirement"]
    SEDone["PreLLMResult<br/>mcp_context, tool_result, empty final_messages"]
  end

  subgraph SCProfile["conversational_semantic_cache_pre_llm: cache-hit profile"]
    direction TB
    SC1["SemanticCacheContextStep<br/>validated interceptor-owned session_cache_payload"]
    SCDone["PreLLMResult<br/>final_messages, mcp_context, langchain_memory"]
  end

  CQ1 --> CQ2
  CQ2 --> CQ2a
  CQ2 --> CQ2b
  CQ2 --> CQ2c
  CQ2a --> CQJoin
  CQ2b --> CQJoin
  CQ2c --> CQJoin
  CQJoin --> CQ3
  CQ3 --> CQ4
  CQ4 --> CQ5
  CQ5 --> CQ6
  CQ6 --> CQ7
  CQ7 --> CQDone

  SE1 --> SE2 --> SE3 --> SE4 --> SEDone
  SC1 --> SCDone

  RunPreBoundary["RunPreLLMProfileStep boundary<br/>fails early if the selected profile does not satisfy its declared output contract"]
  RunPreBoundary -. "validates" .-> CQDone
  RunPreBoundary -. "validates" .-> SEDone
  RunPreBoundary -. "validates" .-> SCDone

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class CQ1,CQ2,CQ2a,CQ2b,CQ2c,CQJoin,CQ3,CQ5,CQ7,CQDone,SE1,SE2,SE4,SEDone,SC1,SCDone det;
  class CQ4 llm;
  class CQ6,SE3 mcp;
  class RunPreBoundary fail;
```

## 3. Tool Stage, Evidence Planning, And Evidence Injection

```mermaid
flowchart TD
  ToolStep["ToolExecutionStep"] --> Adapter["MCPServerToolStageAdapter"]
  Adapter --> Discover["Discovery<br/>MCPToolLoader -> get_available_tools<br/>bounded reconnect after stale transport"]
  Discover --> Select["Selection<br/>generic help skip, conversational skip,<br/>active_tools deterministic, else LLMToolSelector"]
  Select --> Prepare["Preparation<br/>ids, arg hydration, dedupe, read-only collapse,<br/>retrieval/draft safety nets, policy cap, filters, scope, budget hints"]
  Prepare --> Plan["Evidence planning<br/>ContractBoundEvidencePlanner"]
  Plan --> StatusSet["EvidencePlan.status<br/>planned, not_applicable, no_evidence_needed,<br/>scope_required, clarification_required,<br/>provider_unavailable, planner_invalid,<br/>policy_blocked, budget_exceeded"]
  Plan --> Execute["Execution<br/>ArtifactBoard dependency phases or parallel ToolInvoker"]
  Execute --> Recover["Recovery<br/>only if all results empty, no active_tools, document-grounded"]
  Recover --> Postprocess["Postprocessing<br/>ToolResultProcessor and EnvelopeNormalizer"]
  Postprocess --> Result["ToolStageResult<br/>selection_message, tool_calls, tool_result_messages,<br/>tool metadata, execution_warnings"]

  Select --> ToolLLM["fast LLM bind_tools<br/>tool metadata is source of truth"]
  Plan --> Required["Required evidence skeleton<br/>deterministic from requires/provides/input_contract"]
  Plan --> Optional["Optional evidence path<br/>only when optional_llm_enabled=true<br/>fast LLM strict JSON then validation"]
  Recover --> AltLLM["fast LLM alternative query generation<br/>JSON array of three alternatives"]

  Required --> Consumer["Consumer tool requires evidence_chunks"]
  Optional --> OptionalConsumer["Consumer tool accepts evidence_chunks optionally"]
  Consumer --> Scope["Trusted scope?<br/>filters.document_id, filters.document_ids, filters.project_id,<br/>or concrete scope-continuity focus"]
  OptionalConsumer --> Scope

  Scope -- "missing required scope" --> ScopeRequired["scope_required<br/>provider is not guessed"]
  Scope -- "optional, no scope, explicit document intent" --> Clarify["clarification_required"]
  Scope -- "optional, no document intent" --> NoEvidence["no_evidence_needed"]
  Scope -- "scope present" --> ProviderNode["EvidencePlanNode<br/>provider=document_search<br/>source=uploaded_documents<br/>budget max_items/max_tokens/timeout_ms<br/>sufficiency min_items/requires_citations/on_insufficient"]

  ProviderNode --> Apply["apply_evidence_plan<br/>insert provider before consumer<br/>inject scope and result budget"]
  Apply --> SearchCall["Execute provider call: document_search"]
  SearchCall --> Chunks["evidence_chunks artifact<br/>results, citations, source refs"]
  Chunks --> Suff{"min_items met?"}
  Suff -- "yes" --> Inject["Inject evidence_chunks into consumer target_arg<br/>add _artifact_context_meta"]
  Inject --> ConsumerRun["Execute consumer tool with evidence"]
  Suff -- "no and on_insufficient=block" --> Block["EVIDENCE_INSUFFICIENT<br/>consumer blocked"]
  Suff -- "no and on_insufficient=degrade" --> Degrade["degrade<br/>consumer may proceed without sufficient optional evidence"]
  Suff -- "no and on_insufficient=clarify" --> Clarify2["clarify<br/>needs better scope or source"]

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class Prepare,Required,Scope,ProviderNode,Apply,Chunks,Suff,Inject,Result,NoEvidence,StatusSet det;
  class Select,ToolLLM,Plan,Optional,Recover,AltLLM llm;
  class ToolStep,Adapter,Discover,Execute,Postprocess,SearchCall,ConsumerRun mcp;
  class ScopeRequired,Clarify,Block,Degrade,Clarify2 fail;
```

## 4. CE To MCP Server Runtime

```mermaid
flowchart TD
  CE["Context Engine<br/>MCPServerToolStageAdapter"] --> Transport["MultiServerTransport<br/>MCP Streamable HTTP /mcp"]
  Transport --> Get["MCP meta-tool: get_available_tools"]
  Transport --> Exec["MCP meta-tool: execute_tool"]

  Get --> GatewayGet["tool_gateway.get_available_tools"]
  GatewayGet --> Catalog["ToolCatalog.get_tools_for_business<br/>filtered by business_id, domain, tier, category"]
  Catalog --> ToolDefs["Tool definitions returned to CE<br/>input_schema, output_schema, provides, requires,<br/>input_contract, side_effect, contract_role, selection_visibility"]

  Exec --> GatewayExec["tool_gateway.execute_tool<br/>single public MCP access-control point"]
  GatewayExec --> ACL{"Tool exists, enabled,<br/>tier allowed, vertical allowed?"}
  ACL -- "no" --> Denied["TOOL_NOT_FOUND, TOOL_DISABLED,<br/>UPGRADE_REQUIRED, DOMAIN_MISMATCH"]
  ACL -- "yes" --> TE["ToolExecutor<br/>catalog lookup, idempotency guard,<br/>timeout runner, recorder"]

  TE --> Router["ToolImplementationRouter"]
  Router --> Template["TemplateExecutor<br/>resolve inputs, validate schema,<br/>render template, call LLM, validate output"]
  Router --> Native["NativeExecutor<br/>validate schema, resolve inputs,<br/>call Python handler"]
  Router --> Other["composite or external executor<br/>registered implementation path"]

  Template --> Registry1["InputResolverRegistry"]
  Native --> Registry2["InputResolverRegistry"]
  Registry1 --> DocResolver["DocumentResolver<br/>document_id -> full document_text<br/>concatenates chunks up to cap"]
  Registry1 --> MultiDoc["MultiDocumentResolver<br/>document_ids -> document_texts"]
  Registry2 --> DocResolver
  Registry2 --> MultiDoc

  Template --> TemplateLLM["MCP template tool LLM<br/>tool-specific model, max_tokens, temperature"]
  Native --> HandlerRegistry["NativeHandlerRegistry"]
  HandlerRegistry --> DocSearch["DocumentSearchHandler<br/>overview, vector, text, lexical fallback"]
  DocSearch --> Mongo["Business Service MongoDB<br/>documents and document_chunks via DocumentCorpusProtocol"]

  TE --> Recorder["ToolExecutionRecorder<br/>execution logs, completion logging, analytics"]
  TemplateLLM --> Result["ExecutionResult<br/>success/error, data, latency_ms, tokens_used"]
  DocSearch --> Result
  Denied --> Result
  Result --> Exec
  Exec --> ToolMessage["CE receives ToolMessage content"]

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class ACL,ToolDefs,DocResolver,MultiDoc det;
  class Template,TemplateLLM llm;
  class CE,Transport,Get,Exec,GatewayGet,Catalog,GatewayExec,TE,Router,Native,Other,Registry1,Registry2,HandlerRegistry,DocSearch,Mongo,Result,ToolMessage mcp;
  class Recorder asyncStep;
  class Denied fail;
```

## 5. Post-LLM, LLM Usage Points, Caches, DI, And Degradation

The same runtime facts are split into connected decision views: post-LLM execution, LLM call sites, cache read/write positions, DI ownership, and degradation outcomes.

```mermaid
flowchart TD
  subgraph PostRuntime["5A. Post-LLM runtime flow"]
    direction TB
    Prompt["PromptBuildStep or SemanticCacheContextStep<br/>writes final_messages"] --> LLMExec["DefaultLLMExecutor<br/>ModelSelector chooses model tier, label, timeout"]
    LLMExec --> Pass1["Pass 1 answer<br/>response text + token usage"]
    Pass1 --> KBDecision{"Run KB refinement?<br/>selected templates, exemplars, checklists<br/>and substantial textual output"}
    KBDecision -- "yes" --> KBExec["DefaultKBRefinementExecutor<br/>refinement LLM + structured JSON parse<br/>source/evidence context + fact validation"]
    KBDecision -- "no" --> GroundInput["Answer text selected for grounding"]
    KBExec -- "accepted" --> GroundInput
    KBExec -- "parse, validation, timeout, or executor error" --> KBFailOpen["Return Pass 1<br/>add KB_REFINEMENT_* degraded warning"]
    KBFailOpen --> GroundInput

    GroundInput --> Ground["AnswerGroundingStep<br/>deterministic structural no-IO guard<br/>observation fields into context_strategy.actual"]
    Ground --> Post["PostLLMStep<br/>DefaultPostLLMExecutor schedules background work"]
    Post --> Public["PublicResponseStep<br/>response envelope with context_strategy.recipe_name"]

    Post -. "fire-and-forget" .-> Persist["PersistenceCoordinator<br/>session memory write, rolling summary,<br/>MongoDB session checkpoint"]
    Persist --> SummaryLLM["summarization LLM<br/>compression, rollup,<br/>summary cap re-compression"]
    Post -. "fire-and-forget" .-> KBUsage["KB usage tracking to Business Service<br/>bounded warning-only call"]
    Post -. "fire-and-forget" .-> Hooks["PostTurnHookProtocol hooks<br/>structural eval event + optional semantic judge<br/>analytics in eval_events"]
  end

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class Prompt,Pass1,KBDecision,GroundInput,Ground,Public det;
  class LLMExec,KBExec,SummaryLLM llm;
  class Post,Persist,KBUsage,Hooks asyncStep;
  class KBFailOpen fail;
```

```mermaid
flowchart LR
  subgraph LLMInventory["5B. All runtime LLM call sites and model roles"]
    direction TB

    subgraph PreLLMCalls["Before primary answer synthesis"]
      direction LR
      PlanRefine["ContextPlanRefinementStep<br/>fast LLM, optional<br/>rewrite/focus refinement"]
      ToolSelect["MCPServerToolStageAdapter selection<br/>fast LLM<br/>selected tool contracts"]
      EvidencePlan["Evidence planning optional path<br/>deterministic skeleton first<br/>fast LLM only when optional_llm_enabled=true<br/>and ambiguous optional evidence exists"]
      Recovery["Retrieval recovery<br/>fast LLM alternative query generation<br/>only after empty tool results"]
    end

    subgraph MCPToolCalls["MCP Server tool execution"]
      direction LR
      TemplateTool["TemplateExecutor<br/>MCP tool model from implementation.model<br/>tool-specific max_tokens and temperature"]
    end

    subgraph ResponseCalls["Response generation"]
      direction LR
      Synth["DefaultLLMExecutor<br/>synthesis LLM for Pass 1 answer"]
      Strong["ModelSelector strong role<br/>available by execution policy, tier, and request need"]
      Refine["DefaultKBRefinementExecutor<br/>refinement LLM for Pass 2"]
    end

    subgraph MemoryCalls["After response is built"]
      direction LR
      Summary["Memory compression and summaries<br/>summarization LLM<br/>rolling summary and recap maintenance"]
      SemanticJudge["SemanticGroundingEvalHook<br/>fast LLM, opt-in observe mode<br/>document-grounded cache-miss eval only"]
    end
  end

  PlanRefine --> Synth
  ToolSelect --> EvidencePlan
  EvidencePlan --> TemplateTool
  Recovery --> TemplateTool
  TemplateTool --> Synth
  Synth --> Refine
  Strong -. "candidate model role for synthesis or routed work" .-> Synth
  Synth -. "turn state" .-> Summary
  Synth -. "answer + evidence telemetry" .-> SemanticJudge

  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  class PlanRefine,ToolSelect,EvidencePlan,Recovery,TemplateTool,Synth,Strong,Refine,Summary,SemanticJudge llm;
```

```mermaid
flowchart TD
  subgraph CacheRuntime["5C. Cache layers and runtime read/write positions"]
    direction TB

    Request["POST /v1/context-engine request<br/>concrete business_id + user_id required"] --> L2Gate{"Response cache eligible?<br/>enabled, not skip_cache,<br/>and concrete session_id present"}
    L2Gate -- "no" --> CacheBypass2["Bypass response cache<br/>run conversational_query stateless or uncached"]
    L2Gate -- "yes" --> L2Read["Layer 2 response cache read<br/>CacheInterceptor before RecipeRequestProcessor"]
    L2Read --> Exact{"Tier 1 exact hit?"}
    Exact -- "yes" --> ExactReturn["Return cached InternalResponseBundle<br/>no recipe processor runs<br/>cache_hit_served hooks may run"]
    Exact -- "no" --> Semantic{"Tier 2 session semantic hit?<br/>requires config enabled + request policy opt-in"}
    Semantic -- "yes" --> SemanticRecipe["Run conversational_semantic_cache_continuation recipe<br/>same endpoint, semantic-hit recipe"]
    Semantic -- "no, disabled, bypassed, or read failed" --> QueryRecipe["Run conversational_query recipe"]
    CacheBypass2 --> QueryRecipe

    QueryRecipe --> ToolInvoker["ToolInvoker inside ToolExecutionStep"]
    ToolInvoker --> L1Read["Layer 1 MCPToolCache read<br/>requires concrete business_id + user_id<br/>exact + semantic tool-result cache"]
    L1Read -- "hit" --> ToolCached["Return cached tool result envelope"]
    L1Read -- "miss" --> MCPExec["Execute MCP tool over Streamable HTTP"]
    MCPExec --> L1Write["Layer 1 write<br/>tool-result cache update when eligible"]

    QueryRecipe --> PromptOrder["Stable provider message ordering<br/>system and high-attention context first"]
    SemanticRecipe --> PromptOrder
    PromptOrder --> L0["Layer 0 provider prefix cache<br/>automatic provider-side reuse<br/>no explicit CE read/write API"]
    L0 --> ProviderLLM["Provider LLM call"]

    ProviderLLM --> Public["PublicResponseStep builds response"]
    Public --> L2Write["Layer 2 response cache write<br/>schedule_response_cache_write<br/>cache-safe strategy subset only<br/>fire-and-forget after cache miss"]
    L2Write --> L2Store["Response cache store<br/>response text + compact tool/source refs<br/>Tier 1 exact index<br/>Tier 2 session semantic index only with request opt-in"]

    ArtifactInjected["Runtime artifacts injected into tool args"] -. "skip tool-result cache for freshness" .-> L1Read
  end

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef cache fill:#e3f2fd,stroke:#1565c0,color:#082b4c;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class Request,L2Gate,Exact,Semantic,ExactReturn,SemanticRecipe,QueryRecipe,PromptOrder,Public,ArtifactInjected det;
  class ProviderLLM llm;
  class L2Read,L1Read,ToolCached,L1Write,L0,L2Write,L2Store cache;
  class L2Write asyncStep;
  class CacheBypass2 fail;
  class ToolInvoker,MCPExec mcp;
```

```mermaid
flowchart TD
  subgraph DIHierarchy["5D. DI hierarchy and recipe ownership"]
    direction TB
    Core["CoreInfraContainer<br/>config, runtime overrides, MongoDB, Redis,<br/>session stores, LLM roles, telemetry"]
    CEC["ContextEngineContainer<br/>feature composition root<br/>shared capabilities + named recipe containers"]
    Core --> CEC

    subgraph SharedCapabilities["Shared capability containers"]
      direction LR
      CacheC["CachingContainer<br/>response cache, tool cache,<br/>embeddings, similarity"]
      MCPC["MCPServerAdapterContainer<br/>transport, discovery, selection,<br/>preparation, evidence planner,<br/>execution, recovery, materialization, postprocessing"]
      LoadC["ContextLoadingContainer<br/>session memory, Business Service KB,<br/>cross-session checkpoints"]
      FusionC["FusionContainer<br/>context needs, scope continuity,<br/>plan refiner, MCP context assembly,<br/>prompt builder"]
      ModelC["ModelRoutingContainer<br/>ModelSelector by request policy,<br/>tier, timeout"]
      QualityC["AnswerQualityContainer<br/>structural guard, eval writer,<br/>optional semantic grounding hook"]
      PostC["PostTurnContainer<br/>persistence coordinator and summarization"]
    end

    subgraph RecipeContainers["Named route recipe containers"]
      direction LR
      CQC["ConversationalQueryContainer<br/>full query recipe, profile, processor"]
      SCC["ConversationalSemanticCacheContinuationContainer<br/>Tier 2 semantic hit recipe, profile, processor"]
      SEC["StructuredExtractionContainer<br/>lean extraction recipe, profile, processor"]
    end

    CEC --> CacheC
    CEC --> MCPC
    CEC --> LoadC
    CEC --> FusionC
    CEC --> ModelC
    CEC --> QualityC
    CEC --> PostC
    CEC --> CQC
    CEC --> SCC
    CEC --> SEC
  end

  classDef di fill:#f3e5f5,stroke:#8e24aa,color:#3d0f49;
  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;

  class Core,CEC,CacheC,LoadC,FusionC,ModelC,QualityC,PostC,CQC,SCC,SEC di;
  class MCPC mcp;
```

```mermaid
flowchart TD
  subgraph Degradation["5E. Failure and degradation outcomes"]
    direction TB

    AdmissionFail["Admission limit reached"] --> AdmissionOutcome["CE_ADMISSION_LIMIT_REACHED<br/>HTTP 503 + Retry-After before route handler"]
    IdentityFail["Missing business_id or user_id"] --> IdentityOutcome["CE_IDENTITY_REQUIRED<br/>HTTP 400 before cache/tool/memory access"]
    CacheScopeFail["Missing session_id or invalid cache scope"] --> CacheScopeOutcome["Bypass response cache<br/>continue to selected recipe without shared response-cache state"]
    CacheFail["Cache read/write fails"] --> CacheOutcome["CACHE_BYPASSED warning<br/>continue to conversational_query or return response without cache write"]
    SessionFail["SessionMemoryLoadingStep fails"] --> SessionOutcome["Fallback in-memory session memory<br/>continue with load warning"]
    KBFail["KnowledgeBaseLoadingStep fails"] --> KBOutcome["Proceed without KB entries<br/>preserve warning/load error"]
    CrossFail["CrossSessionLoadingStep fails"] --> CrossOutcome["Continue without cross-session context<br/>preserve load error"]
    RefinerFail["ContextPlanRefinementStep timeout, error, or low confidence"] --> RefinerOutcome["Keep deterministic context plan<br/>preserve original query and safe preload decisions"]
    MCPStageFail["MCPServerToolStageAdapter unexpected error"] --> MCPStageOutcome["Return empty ToolStageResult<br/>attach debug_logs instead of crashing the full recipe"]
    ToolTimeout["ToolInvoker or MCP ToolExecutionRunner timeout"] --> ToolOutcome["Return ToolMessage error<br/>tool failure visible to prompt/response trace"]
    EvidenceScope["Required evidence has no executable scope"] --> ScopeOutcome["scope_required evidence status<br/>do not infer document from filename or query text"]
    EvidenceInsufficient["Evidence provider returns insufficient artifacts"] --> EvidenceOutcome["on_insufficient decides block, degrade, or clarify<br/>min_items and sufficiency contract drive behavior"]
    LLMTimeout["Pass 1 LLM timeout or invocation failure"] --> LLMOutcome["Raise LLMInvocationError<br/>request fails before public envelope"]
    KBRefineFail["KB Pass 2 parse, validation, timeout, or error"] --> KBRefineOutcome["Return Pass 1<br/>add KB_REFINEMENT_* degraded warning"]
    PostFail["PostLLMStep background work fails"] --> PostOutcome["Log and swallow after response<br/>user response is already built"]
  end

  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;
  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;

  class AdmissionFail,IdentityFail,CacheScopeFail,CacheFail,SessionFail,KBFail,CrossFail,RefinerFail,MCPStageFail,ToolTimeout,EvidenceScope,EvidenceInsufficient,LLMTimeout,KBRefineFail,PostFail fail;
  class AdmissionOutcome,IdentityOutcome,CacheScopeOutcome,CacheOutcome,SessionOutcome,KBOutcome,CrossOutcome,RefinerOutcome,ScopeOutcome,EvidenceOutcome,LLMOutcome,KBRefineOutcome det;
  class MCPStageOutcome,ToolOutcome mcp;
  class PostOutcome asyncStep;
```

Legend: green = deterministic, orange = LLM involved, blue = cache, purple = MCP boundary/runtime, gray = fire-and-forget async, red = failure/degradation, violet = DI wiring.

## Decision Context

Use this section when deciding whether a new recipe can skip, replace, or reorder a step. The diagrams show runtime order; these tables show contracts, ownership, and decision pressure.

### Request Contracts

| Route | Model | Required fields | Optional/control fields that change behavior | Scope rule |
|---|---|---|---|---|
| `POST /v1/context-engine` | `context_engine.models.request.Request` | `request_id`, `business_id`, `user_id`, `query` | `domain`, `tier`, `session_id`, `conversation_id`, `active_tools`, `document_filenames`, `idempotency_key`, `region`, `data_type`, `metadata`, `filters`, `preferences`, `response_mode`, `debug` | Route guard rejects missing tenant/user identity before cache, memory, or tools. Executable evidence scope must be in `filters.document_id`, `filters.document_ids`, `filters.project_id`, or concrete scope-continuity focus. `document_filenames` are labels only unless BS resolved them into filters. |
| `POST /v1/context-engine/extract` | `StructuredExtractionRequest` | `business_id`, `user_id`, `query` | `domain`, `tier`, `document_ids`, `project_id`, `response_mode`, `token_budget`, `active_tools`, `request_id`, `metadata` | Route guard rejects missing tenant/user identity. Request builder converts `document_ids` and `project_id` to CE `filters`; `token_budget` becomes `filters.token_budget` and `metadata.execution_policy.max_response_tokens`. |
| BS Ask AI proxy | `AskAiRequest` | Browser user query plus authenticated BS identity | `record_scope`, `matter_id`, `project_id`, `active_tools`, `document_filenames`, `filters`, `metadata`, `response_mode`, `idempotency_key` | BS injects trusted `business_id`, `user_id`, `domain`, `tier`; BS resolves explicit document, matter, or project scope before CE retrieval. |

### Support Endpoints And Non-Recipe Paths

| Endpoint | Runtime owner | Recipe? | Current behavior |
|---|---|---|---|
| `OPTIONS /v1/context-engine` | Query router | No | Returns CORS preflight headers directly. |
| `DELETE /v1/context-engine/cache/{business_id}` | `CacheInterceptor` | No | Invalidates response-cache entries for the business. Requires CE API key. |
| `GET /v1/context-engine/cache/stats` | `CacheInterceptor` | No | Returns Tier 1/Tier 2 cache stats. Requires CE API key. |
| `POST /v1/context-engine/extract-style` | `StyleExtractor` | No | Internal style-KB suggestion path. Requires CE API key. Calls LLM; on any error returns `success=true` with `entries=[]`. |
| `GET /v1/context-engine/session/{session_id}/summary` | CE session checkpoint store | No | Requires CE API key plus concrete `business_id` and `user_id` query params. Reads `context-engine.session_memory_checkpoints` scoped by business/user/session; on miss/error returns empty summary envelope. |

### Response Contracts

| Path | Public envelope | Must preserve |
|---|---|---|
| Conversational query | `ContextEngineQueryResponse(success, data=CEResponseData, error)` | `data.response`, `response_mode`, `tools_used`, `sources`, `token_usage`, `context_strategy`, `execution_warnings`, `cache`, `debug_logs`. |
| Exact response-cache hit | Same `CEResponseData` via cached `InternalResponseBundle` | No recipe processor runs, but `cache.hit=true`, cache tier, minimal structural grounding metadata, and `context_strategy.recipe_name` must still be present. |
| Semantic session-cache hit | Same `CEResponseData` after `conversational_semantic_cache_continuation` | `context_strategy.recipe_name=conversational_semantic_cache_continuation`; tools are skipped but cached tool evidence may be reused for synthesis/grounding. |
| Structured extraction | `MCPResponse(success=true, data={status,response,structured_data,token_usage,model_name,degradation_level,degraded_reason})` | CE transport success is separate from extraction status. A pipeline/tool failure returns `status=failed` in `data`, not a raw transport crash. |

### PipelineContext Data Dependencies

| Step | Reads | Writes | Downstream dependency | Safe-to-skip condition |
|---|---|---|---|---|
| `ContextNeedsStep` | `request`, detector | `context_needs` | KB/cross-session loaders, scope continuity, plan refinement, `context_strategy` seed | Only if the recipe does not use context loading, scope continuity, KB auto-apply, cross-session memory, or plan trace. |
| `SessionMemoryLoadingStep` | `request.business_id`, `session_id`, `user_id` | `langchain_memory`, `session_context` | Context plan refinement, prompt build, semantic continuity, PostLLM persistence | Skip only for stateless/tool-only recipes that do not synthesize from chat history. Missing `session_id` is allowed but produces stateless/in-memory behavior and response-cache bypass. |
| `KnowledgeBaseLoadingStep` | `request.metadata.kb_entry_ids`, `filters`, `context_needs` | `kb_entries`, `business_resources`, load metadata/errors | MCP context assembly, prompt build, KB refinement | Skip when the recipe must not use BS KB. Structured extraction currently skips it. |
| `CrossSessionLoadingStep` | `context_needs.needs_cross_session` | `cross_session_context`, `business_resources`, load metadata/errors | MCP context assembly and prompt build | Skip unless the recipe explicitly supports cross-session recall. |
| `ScopeContinuityStep` | validated `request.filters`, `langchain_memory`, `session_context.meta.scope_ledger`, recent `ce_meta.scope` | `active_focus`, `scope_decision`, `scope_ledger` | Evidence planner, MCP materialization, plan refinement, `context_strategy.actual.scope_*` | Skip only for recipes without session memory or multi-turn retrieval. It is deterministic and never turns filename-only labels into retrieval scope. |
| `ContextPlanRefinementStep` | `request`, `context_needs`, `langchain_memory`, trusted filenames, `active_focus` | refined `context_needs`, maybe copied `request.query` | MCP context, tool selection/retrieval query | Skip for recipes that do not need follow-up rewriting. When `active_tools` is set, LLM refinement is skipped. |
| `MCPContextAssemblyStep` | `request`, optional `langchain_memory`, `business_resources`, `active_focus`, `scope_decision`, `scope_ledger`, `context_needs` | `mcp_context` with `policy`, KB context, memory, `context_strategy` | Tool execution, prompt build, grounding, response strategy | Required for any recipe that executes tools or builds a normal CE prompt. Structured extraction uses it without chat memory. |
| `ToolExecutionStep` | `mcp_context`, MCP adapter | `tool_result`, `mcp_context.tool_results`, tool metadata, tool-stage summary | Prompt build, structured response, sources, grounding | Skip only for pure LLM or cache-context recipes that already have prompt/evidence context. |
| `PromptBuildStep` | `mcp_context`, `tool_result`, `langchain_memory` | `final_messages`, `debug_logs`, `pre_llm_result` | `LLMSynthesisStep` | Skip for structured extraction because no synthesis follows; use `ToolResultPreLLMResultStep` instead. |
| `SemanticCacheContextStep` | validated `metadata.session_cache_payload` | `mcp_context`, `langchain_memory`, `final_messages`, `context_strategy`, `pre_llm_result` | Semantic-cache continuation LLM/grounding/PostLLM | Only selected by `CacheInterceptor`; client-supplied payload is not trusted. |
| `ToolResultPreLLMResultStep` | `mcp_context`, `tool_result` | empty `final_messages`, `debug_logs`, `pre_llm_result` | `StructuredResponseStep` | Only for tool-result recipes that return structured output without LLM synthesis. |
| `LLMSynthesisStep` | `pre_llm_result.final_messages`, `mcp_context.policy` | `llm_result`, `response_mode`, `evidence_messages`, `context_strategy` | KB refinement, grounding, PostLLM, public response | Skip only when the route response is entirely tool-derived. |
| `KBRefinementStep` | `llm_result`, KB context, request policy | updated `llm_result`, `kb_refinement_triggered` | Grounding and final response | Conditional; runs only when selected KB templates/exemplars/checklists justify Pass 2. |
| `AnswerGroundingStep` | answer text, tool messages, request filters, `context_strategy` | `grounding_result`, structural grounding fields under `context_strategy.actual` | Public response and eval hooks | Should stay inline for user-visible answers; no network IO and no semantic truth judgment. |
| `PostLLMStep` | `request`, `mcp_context`, `llm_result`, `grounding_result`, KB usage | schedules async persistence/hooks | Session memory, summaries, checkpoints, structural/semantic eval events, KB usage | Skip only for routes that intentionally do not write conversational memory or telemetry. |
| `PublicResponseStep` | `llm_result`, `tool_result`, `grounding_result`, `context_strategy` | `response_bundle` | HTTP response and response-cache write | Required for conversational response routes. |
| `StructuredResponseStep` | `tool_result`, `context_strategy`, request | `response_bundle` with `structured_data` | `/extract` HTTP response | Required for structured extraction and future tool-only machine-readable recipes. |

### Recipe Output Contracts

| Recipe | Pre-LLM profile | Required context/result fields | Why it matters |
|---|---|---|---|
| `conversational_query` | `conversational_query_pre_llm` | context: `mcp_context`, `tool_result`, `langchain_memory`; result: `mcp_context`, `langchain_memory`, non-empty `final_messages` | Downstream LLM synthesis needs prompt messages, memory, tool results, and traceable MCP context. |
| `conversational_semantic_cache_continuation` | `conversational_semantic_cache_pre_llm` | context: `mcp_context`, `final_messages`; result: `mcp_context`, non-empty `final_messages` | Cache-hit continuation skips discovery/tool execution but still synthesizes a fresh answer from trusted cached context. |
| `structured_extraction` | `structured_extraction_pre_llm` | context: `mcp_context`, `tool_result`; result: `mcp_context` | Extraction returns tool output directly; prompt messages and chat memory are intentionally absent. |

### Pipeline Runner Contracts

| Contract | Current runtime truth | Decision consequence |
|---|---|---|
| Static step ordering | `PipelineRunner` builds a combined `StepContract` and raises `PipelineContractError` when a step requires fields no earlier step provides. | New recipes must fail at construction when composition is invalid, not after traffic reaches a downstream `AttributeError`. |
| Runtime gating | Every step owns `should_run(context)`. The runner skips false steps without mutating context. | Conditional behavior belongs in the step that owns that capability, not in a recipe branch that turns into another use case. |
| Failure policy | `StepContract.failure_policy` is `fail_request`, `degrade`, or `warn_continue`. `KBRefinementStep` and `AnswerGroundingStep` degrade; most core steps fail the recipe. | Optional quality steps can degrade; required response-shaping steps should fail clearly. |
| Step timeout | `StepContract.timeout_ms` is enforced by `PipelineRunner` and `ParallelStepGroup` when set. Most hot-path IO still has executor-specific deadlines. | Add timeout only where the step can safely degrade or where a clearer boundary is needed. |
| Parallel siblings | `ParallelStepGroup` runs enabled child steps concurrently and records child latency. | Keep latency-preserving concurrency inside recipe-owned groups; do not teach the generic runner special scheduling rules. |
| Observability | Runner records `pipeline_step_latency_ms` per step/child when tracker metrics exist, or emits `pipeline_step.{step}.latency_ms`. | Production latency decisions should use runner metrics plus stage-specific telemetry, not intuition. |
| Profile boundary | `RunPreLLMProfileStep` validates `PreLLMProfileOutputContract` after the named profile runner returns. | A recipe may skip steps only if its output contract still proves downstream dependencies are present or intentionally absent. |

### Current Budget Map

| Budget | Current configured value | Runtime meaning |
|---|---:|---|
| Pass 1 synthesis LLM timeout | `45s` standard, `25s` fast, `60s` strong | `DefaultModelSelector` picks by `ExecutionPolicy.llm_tier`; config comments place BS proxy at `55s` and Lambda at `60s`. Verify infra before assuming a `30s` total envelope. |
| MCP tool stage request deadline | `20s` | Whole CE -> MCP tool stage must leave room for synthesis and optional Pass 2. |
| MCP SDK operation timeout | `30s` | Transport-level MCP call timeout; still bounded by CE stage deadline. |
| Tool discovery timeout/cache | `3s`, TTL `300s` | Tool definitions are cached by business/domain/tier/server context. |
| Tool selection timeout | `8s` | Fast LLM tool selection when no active tools or deterministic skip applies. |
| Per-tool execution timeout | `18s` | Each MCP tool call is also bounded by remaining request deadline. |
| Evidence planning timeout | `4s` | Required evidence skeleton is deterministic. Optional evidence LLM planning is launch-gated by `mcp.evidence_planning.optional_llm_enabled`; when enabled it requires strict JSON and contract validation. |
| Context plan refinement timeout | `2s` | Fast LLM rewrite/focus refinement; rejected or timed out refinements keep deterministic plan. |
| KB resolve timeout | `2s` per attempt, up to 3 attempts | CE -> BS KB resolve degrades to no KB on timeout/error. |
| KB refinement Pass 2 timeout | `8s` | Failure returns Pass 1 with warning. |
| PostLLM dispatch timeout | `50s` background | User response has already returned; failures are logged/swallowed. |
| KB usage tracking timeout | `8s` background | CE -> BS usage write is warning-only. |
| Response exact-cache TTL | `180s` | Page refresh/double-submit cache. |
| Session semantic-cache TTL | `3600s`, currently disabled by config | Tier 2 continuation recipe only runs when globally enabled, request explicitly opts in with `metadata.execution_policy.allow_semantic_response_cache=true`, and hit payload validates. |
| Admission control | enabled, `50` concurrent protected CE requests, `2s` retry hint | Middleware rejects over-capacity `/v1/context-engine*` traffic with `CE_ADMISSION_LIMIT_REACHED` before route work begins. `OPTIONS` preflight is exempt. |
| Admission startup config | Required checked-in config plus env overrides | Runtime startup fails if admission-control config cannot be loaded or applied; it must not silently disable the entry gate. |
| Tool-result cache TTL | `300s` default | Layer 1 cache inside `ToolInvoker`; semantic tool cache is disabled unless configured. Tool-cache read/write is skipped without concrete `business_id` and `user_id`. |
| Max LLM context tokens | `48000` | Smart context manager budget for history, summary, KB, tool evidence, and resources. |

### BS, CE, And MCP Ownership

| Concern | Owner | Runtime path |
|---|---|---|
| Browser auth, tenant identity, plan tier, user ownership | BS | Browser -> BS Ask AI proxy -> CE with server-injected `business_id`, `user_id`, `domain`, `tier`, service auth headers. |
| Matter/project/document scope enrichment | BS | `record_scope`, `matter_id`, `project_id`, or explicit selected filename becomes CE `filters.document_ids`, `filters.document_id`, or `filters.project_id`. |
| Prompt assembly, model routing, cache correctness, grounding, memory | CE | Recipes, universal steps, `context_strategy`, `ExecutionPolicy`, response caches, session checkpoints. |
| KB resolve and usage count | BS owns data; CE calls narrow adapter | CE calls BS `/knowledge-base/resolve` before synthesis and `/track-usage` after response. |
| Tool catalog, tool execution, document search, tool logs | MCP | CE calls MCP Streamable HTTP `/mcp` meta-tools; MCP validates tier/domain and executes template/native handlers. |
| Uploaded document metadata/chunks | BS owns data plane; MCP reads through corpus port | `document_search` reads `documents` and `document_chunks` through `DocumentCorpusProtocol`. |
| Runtime eval and session checkpoint storage | CE | `context-engine.eval_events`, `context-engine.session_memory_checkpoints`. |
| AI candidates or business-facing vertical records | BS | CE/MCP may produce candidates only; BS validates and persists accepted product state. |

### Evidence Metadata Example

| Tool | Metadata shape | Planner meaning |
|---|---|---|
| `document_search` | `provides: ["evidence_chunks"]`; input supports `query`, `limit`, `document_id`, `document_ids`, `project_id`; artifact source `uploaded_documents`; citations supported; scope required by artifact metadata | CE can plan it as an evidence provider only when trusted scope exists. MCP executes hybrid document search and returns chunks/citations. |
| `legal_risk_analyzer` | `requires: []`; `provides: ["risk_assessment"]`; `input_contract.accepted_context.evidence_chunks.mode=optional_when_scoped`; `preferred_sources=["uploaded_documents"]`; `min_items=1`; `requires_citations=true`; `on_insufficient="degrade"`; max `12` items and `6000` tokens | CE may inject evidence when the user asks matter/document-specific risk questions and trusted scope exists. Without scope it should answer generally and must not imply uploaded documents were reviewed. |
| Required-evidence tools | `requires: ["evidence_chunks"]` plus accepted-context budget/sufficiency fields | CE plans provider skeleton deterministically. If scope is missing, status becomes `scope_required`; no resolver guessing should replace trusted scope. |

### Evidence Planning Outcome States

| Status | Meaning | Runtime consequence |
|---|---|---|
| `not_applicable` | No selected tools, or selected tools neither require nor accept evidence artifacts. | Tool execution proceeds without evidence provider planning. |
| `planned` | At least one provider node survived deterministic/LLM validation. | `apply_evidence_plan` inserts or updates provider calls, then injects produced artifacts into consumers. |
| `no_evidence_needed` | Optional evidence was not useful, not scoped, disabled, launch-gated, or no optional candidates remained. | Consumer tools run without injected evidence and must not imply scoped documents were reviewed. |
| `scope_required` | A required evidence consumer needs uploaded-document/project scope and CE does not have executable scope. | Evidence provider is not guessed; evidence consumers are blocked with explicit warning/error payloads. |
| `clarification_required` | Optional scoped evidence looked relevant but no trusted scope exists, or planner asked for clarification. | CE records the state; current single-turn path degrades rather than inventing scope. |
| `provider_unavailable` | No selected/allowed provider can produce the required artifact or provider scope is unsupported. | Required consumers block; optional consumers proceed without evidence. |
| `planner_invalid` | Optional LLM planner output failed JSON/contract/deadline validation. | CE does not guess optional evidence; deterministic required plan, if any, still applies. |
| `EVIDENCE_OPTIONAL_LLM_PLANNER_DISABLED` warning | Optional evidence LLM path is disabled by launch config. | Required evidence still plans deterministically; optional evidence does not run an LLM or invent provider calls. |
| `policy_blocked` | Evidence provider insertions would exceed `max_provider_calls` or request `max_tool_calls`. | Provider call is not inserted; required consumers block if their artifact cannot be produced. |
| `budget_exceeded` | Optional planner requested more items/tokens than the consumer contract allows. | Planner node is rejected and CE records the invalid budget state. |

### Evidence Scope Rules

| Input | Executable scope? | Decision |
|---|---|---|
| `filters.document_id="doc-1"` | Yes | Search exactly that document when provider supports `document_id`. |
| `filters.document_ids=["doc-1","doc-2"]` | Yes | Search only those documents. |
| `filters.document_ids=[]` | Yes, empty scope | Search no documents; do not widen to all documents. Sufficiency then controls block/degrade/clarify. |
| `filters.project_id="project-1"` | Yes | Search provider-declared project scope. |
| `metadata.matter_id` only | No | BS must translate matter to concrete `document_ids`. |
| `document_filenames=["Contract.pdf"]` only | No | Filename-only is a label, not retrieval permission. BS may resolve explicit selection to `filters.document_id`. |
| Scope-continuity focus with `document_id`, `document_ids`, or `project_id` | Yes | CE may use concrete prior scope only when the deterministic ledger decision is explicit, recent continued, or unique switch-back. |
| Scope-continuity focus with filename only | No | Helpful for trace/follow-up language, not for retrieval. |

### MCP Resolver Boundary

| Resolver/path | What it does today | Decision warning |
|---|---|---|
| CE evidence planner | Plans `evidence_chunks` from selected tool contracts after discovery/selection and before provider execution. | This is the source of truth for scoped evidence decisions. It trusts only executable filters or concrete scope-continuity focus. |
| `document_search` native handler | Executes hybrid scoped retrieval: explicit empty `document_ids=[]` returns no results; project scope resolves to document IDs; overview, vector, text, lexical, and overview fallback are tried as appropriate. | This is the preferred evidence provider for uploaded documents. |
| MCP resolver registry | Registers only deterministic explicit-input resolvers. No query-to-`document_id` resolver is registered. | Missing document scope must be resolved by BS into filters or by CE evidence planning status, not by MCP guessing. |
| MCP `DocumentResolver` | Resolves `document_id` or filename to `document_text` by concatenating chunks up to the configured cap. | Full-text resolution is expensive and less targeted than evidence chunks; new tools should prefer artifact contracts when possible. |
| MCP `MultiDocumentResolver` | Resolves `document_ids` to per-document text with per-document cap based on token budget. | Useful for legacy multi-doc tools; not a substitute for scoped evidence sufficiency. |

### Session Memory Lifecycle

| Stage | Store/action | Current rules |
|---|---|---|
| Load | Redis or in-memory session store | `SessionMemoryLoadingStep` loads current session history and rolling summary; no `session_id` means stateless in-memory memory. |
| Restore | MongoDB checkpoint -> Redis hydration | If Redis is empty and a checkpoint exists, CE restores summary and recent messages, sets `restored_from_mongodb`, and hydrates Redis. |
| Live retention | Redis TTL | `session_memory.ttl_seconds=259200` (`72h`); max live messages `50`. |
| Summary update | PostLLM background | Rolling summary updates every turn after the second turn when compression strategy runs. |
| Compression trigger | PostLLM background summarization LLM | Compress when token count reaches `85%` of memory budget or turn count reaches `12`; keep recent raw messages. |
| Mongo checkpoint | CE `session_memory_checkpoints` | Current code writes in full mode once cumulative turns are `>=3`; despite the config name, this is a threshold from turn 3 onward, not modulo-only cadence. Saves rolling summary plus up to `16` recent messages. |
| Failure mode | Warning/degraded memory | Session memory load falls back to local memory; PostLLM persistence failures are logged after response. |

### Execution Policy And Cache Correctness

| Contract | Fields | Decision rule |
|---|---|---|
| `ExecutionPolicy` from `metadata.execution_policy` | `allowed_tools`, `blocked_tools`, `max_tool_calls`, `require_tool`, `must_cite`, `max_response_tokens`, `skip_cache`, `cache_write`, `llm_tier` | This is the per-request governance hook for tools, cache, citations, output cap, and model tier. New recipes should consume it through `MCPContext.policy` or executor protocols, not ad hoc metadata reads. |
| Response-cache signature | `active_tools`, trusted `document_filenames`, `domain`, `tier`, `filters`, KB ids, policy subset, `preferences`, `region`, `response_mode`, `data_type` | If a request field can change the answer, include it in the signature before caches can safely serve responses. |
| Identity guard | `business_id`, `user_id` | Both query and extraction routes reject missing concrete identity before response cache, tool cache, session memory, or MCP calls. Do not restore anonymous or business-global cache fallbacks. |
| Response-cache scope | `business_id`, `user_id`, `session_id`, signature hash | Missing `session_id` bypasses response cache. This allows stateless execution without creating shared cache state. |
| Tier 2 semantic response cache | `caching.session_cache.enabled=true` plus `metadata.execution_policy.allow_semantic_response_cache=true` | Semantic response reuse is conservative by default. It must be globally enabled and per-request opted in. |
| Tool-cache scope | `business_id`, `user_id`, tool name, scope hash | Missing user identity skips tool-cache read/write. Do not use `_global_` or business-wide tool-cache keys for user-facing routes. |
| Cache read failure | Warning and proceed | Cache is performance, not correctness. On failure, CE runs the selected recipe. |
| Cache write | Fire-and-forget after miss | Skipped when response is not cacheable or `cache_write=false`. |

### Observability And Debug Decisions

| Need | Primary place to inspect | What it tells you |
|---|---|---|
| Which recipe ran? | `data.context_strategy.recipe_name` | Exact cache, semantic cache continuation, conversational query, or structured extraction. |
| Was launch-safety admission active? | `/health` cache/admission fields and `CE_ADMISSION_LIMIT_REACHED` logs | Whether requests are being rejected before expensive runtime work. |
| Did CE plan or skip evidence? | `context_strategy.actual.evidence_planning_status`, `evidence_planning_mode`, `evidence_plan` | Whether evidence was required, optional, unavailable, scope-required, planned, or skipped. |
| Were tools executed? | `context_strategy.actual.tool_calls_count`, `tool_result_count`, `auto_inserted_tools`, `blocked_tools`, `tools_used` | Whether MCP actually ran the selected/provider tools. |
| Was the answer cached? | `data.cache` and `context_strategy.actual.cache_hit/cache_tier` | Tier 1 exact hit, Tier 2 semantic hit, or miss. |
| Why did cache route a request this way? | `ce_cache_routing_outcome` structured log | Recipe selected, cache hit tier, timing, identity fields, and warning codes for cache bypass/miss/hit decisions. |
| Which model path ran? | `context_strategy.actual.llm_tier`, `llm_model_label`, `llm_timeout_seconds`, `token_usage` | Synthesis model tier, timeout, and token cost. |
| Did KB influence output? | `kb_entries_loaded`, `kb_refinement_triggered`, `kb_refinement_accepted`, warnings | Whether ambient KB was loaded and whether Pass 2 refinement changed the answer. |
| Did structural grounding pass? | `grounding_mode`, `grounding_passed`, `grounding_action`, `grounding_reason` | Observation-mode structural status before response envelope. It is not semantic truth proof. |
| Did semantic grounding judge run? | CE `eval_events` with `grounding_type=semantic` | Only for globally enabled, request-opted-in, document-grounded, cache-miss turns with usable evidence. |
| Where did latency go? | `pipeline_step_latency_ms`, tracker stages, MCP tool execution logs | Per-step CE time plus MCP tool latency and tool-specific execution outcomes. |
| Where are durable traces? | CE `eval_events`, CE `session_memory_checkpoints`, MCP `tool_executions`, BS KB usage counters | Service-owned stores for runtime/eval/tool/product-side effects. Eval events carry bounded answer/evidence excerpts for QA. Response cache stores only serving payload, compact tool/source refs, and a cache-safe `context_strategy` subset. |

### New Recipe Checklist

| Question | Required decision |
|---|---|
| What route selects it? | Add a route/handler bridge that resolves to exactly one `RecipeRequestProcessor` and one named recipe. Exact cache hits remain the only processor bypass. |
| Does the route require identity? | User-facing CE routes must require concrete `business_id` and `user_id` before cache, memory, or MCP. Add a deliberate exception only for non-user support endpoints protected by CE API key. |
| What pre-LLM profile does it need? | Compose only universal steps from `pipeline/steps/`; add reusable steps only if another recipe may use them. |
| What are each step's declared contracts? | Check `StepContract.requires/provides`, `should_run`, `failure_policy`, and timeout behavior before composing the recipe. |
| What fields must the profile produce? | Declare `PreLLMProfileOutputContract` on `RunPreLLMProfileStep`. Fail at the boundary, not deep downstream. |
| Does it need tools or evidence? | Use `MCPContextAssemblyStep` + `ToolExecutionStep`; evidence planning stays inside the CE -> MCP adapter after tool contracts are selected. |
| Does it need final LLM synthesis? | If yes, produce non-empty `final_messages`; if no, return via `StructuredResponseStep` or a new response step with an explicit contract. |
| Does it write memory or telemetry? | Include `PostLLMStep` only when conversational persistence/eval hooks are intended. |
| Can it use caches? | Define whether response cache lookup/write, exact-hit hooks, or session semantic continuation apply; update cache signature if new request fields affect answer correctness. Tier 2 semantic reuse needs both global enablement and explicit request opt-in. |
| Who owns vertical-specific scope or product state? | BS owns scope enrichment and accepted product writes. CE stays vertical-agnostic; MCP exposes tool metadata and executes tools. |
