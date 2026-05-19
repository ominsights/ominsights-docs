# Context Engine Runtime Architecture

Current-state Context Engine runtime map, placed beside `LIVE_QUERY_PIPELINE_TRACE.md`.
These diagrams cover routing, recipes, steps, pre-LLM profiles, evidence planning, MCP execution, LLM usage, caches, DI, and degradation.
Implemented names are used; planned-only ideas are omitted.

## 1. Entry, Cache Selection, And Recipes

```mermaid
flowchart TD
  U["Client request"] --> QR["POST /v1/context-engine"]
  U --> ER["POST /v1/context-engine/extract"]

  QR --> QH["process_conversational_query_request"]
  QH --> CI["CacheInterceptor<br/>Layer 2 response cache selector"]

  CI --> Exact{"Tier 1 exact hit?"}
  Exact -- "yes" --> ExactReturn["Return cached InternalResponseBundle<br/>no RecipeRequestProcessor runs"]
  ExactReturn --> ExactHooks["cache_hit_served hooks<br/>background eval or analytics"]

  Exact -- "no" --> Semantic{"Tier 2 session semantic hit?"}
  Semantic -- "yes" --> SCP["RecipeRequestProcessor<br/>recipe=conversational_semantic_cache_continuation"]
  Semantic -- "no, bypassed, disabled, or cache read failed" --> CQP["RecipeRequestProcessor<br/>recipe=conversational_query"]

  ER --> BuildExtract["build_structured_extraction_request<br/>forwards filters and allowed_tools"]
  BuildExtract --> EH["process_structured_extraction_request"]
  EH --> SEP["RecipeRequestProcessor<br/>recipe=structured_extraction"]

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

  CI -. "cache read failure" .-> CacheBypass["CACHE_BYPASSED<br/>continue to conversational_query"]
  CacheBypass --> CQP

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef cache fill:#e3f2fd,stroke:#1565c0,color:#082b4c;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class U,QR,ER,QH,BuildExtract,EH,CQP,SCP,SEP,CQR,SCR,SER,CQPre,SCPre,SEPre,CQG,SCG,CQPub,SCPub,SEResp,Response det;
  class CI,Exact,ExactReturn,Semantic cache;
  class CQLLM,CQKB,SCLLM llm;
  class CQPost,SCPost,ExactHooks asyncStep;
  class CacheBypass fail;
```

## 2. Universal Step Pool And Recipe-Owned Pre-LLM Profiles

```mermaid
flowchart TD
  subgraph Pool["Universal step pool: context_engine/pipeline/steps"]
    RunPre["RunPreLLMProfileStep"]
    LLM["LLMSynthesisStep"]
    KBRef["KBRefinementStep"]
    Ground["AnswerGroundingStep"]
    Post["PostLLMStep"]
    Public["PublicResponseStep"]
    Structured["StructuredResponseStep"]
    Needs["ContextNeedsStep"]
    Session["SessionMemoryLoadingStep"]
    KBLoad["KnowledgeBaseLoadingStep"]
    Cross["CrossSessionLoadingStep"]
    PlanRefine["ContextPlanRefinementStep"]
    MCPAsm["MCPContextAssemblyStep"]
    ToolExec["ToolExecutionStep"]
    Prompt["PromptBuildStep"]
    ToolOnly["ToolResultPreLLMResultStep"]
    SemCtx["SemanticCacheContextStep"]
  end

  subgraph CQProfile["conversational_query_pre_llm"]
    CQ1["ContextNeedsStep<br/>deterministic plan seed"]
    CQ2["ParallelStepGroup: context_loading"]
    CQ2a["SessionMemoryLoadingStep<br/>Redis or store backed memory"]
    CQ2b["KnowledgeBaseLoadingStep<br/>BS KB only when selected or needed"]
    CQ2c["CrossSessionLoadingStep<br/>only on explicit cross-session intent"]
    CQ3["ContextPlanRefinementStep<br/>active focus plus optional fast LLM rewrite"]
    CQ4["MCPContextAssemblyStep"]
    CQ5["ToolExecutionStep"]
    CQ6["PromptBuildStep"]
    CQDone["PreLLMResult<br/>final_messages, mcp_context, langchain_memory"]
  end

  subgraph SEProfile["structured_extraction_pre_llm"]
    SE1["ContextNeedsStep"]
    SE2["MCPContextAssemblyStep"]
    SE3["ToolExecutionStep"]
    SE4["ToolResultPreLLMResultStep<br/>no prompt build, no synthesis"]
  end

  subgraph SCProfile["conversational_semantic_cache_pre_llm"]
    SC1["SemanticCacheContextStep<br/>validated session_cache_payload -> MCPContext and final_messages"]
  end

  RunPre -.-> CQProfile
  RunPre -.-> SEProfile
  RunPre -.-> SCProfile

  Needs -.-> CQ1
  Session -.-> CQ2a
  KBLoad -.-> CQ2b
  Cross -.-> CQ2c
  PlanRefine -.-> CQ3
  MCPAsm -.-> CQ4
  ToolExec -.-> CQ5
  Prompt -.-> CQ6
  ToolOnly -.-> SE4
  SemCtx -.-> SC1

  CQ1 --> CQ2
  CQ2 --> CQ2a
  CQ2 --> CQ2b
  CQ2 --> CQ2c
  CQ2a --> CQ3
  CQ2b --> CQ3
  CQ2c --> CQ3
  CQ3 --> CQ4 --> CQ5 --> CQ6 --> CQDone

  SE1 --> SE2 --> SE3 --> SE4

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef mcp fill:#ede7f6,stroke:#5e35b1,color:#1f0d3d;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;

  class RunPre,Ground,Public,Structured,Needs,Session,KBLoad,Cross,MCPAsm,Prompt,ToolOnly,SemCtx,CQ1,CQ2,CQ2a,CQ2b,CQ2c,CQ4,CQ6,CQDone,SE1,SE2,SE4,SC1 det;
  class LLM,KBRef,PlanRefine,CQ3 llm;
  class ToolExec,CQ5,SE3 mcp;
  class Post asyncStep;
```

## 3. Tool Stage, Evidence Planning, And Evidence Injection

```mermaid
flowchart TD
  ToolStep["ToolExecutionStep"] --> Adapter["MCPServerToolStageAdapter"]
  Adapter --> Discover["Discovery<br/>MCPToolLoader -> get_available_tools<br/>bounded reconnect after stale transport"]
  Discover --> Select["Selection<br/>generic help skip, conversational skip,<br/>active_tools deterministic, else LLMToolSelector"]
  Select --> Prepare["Preparation<br/>ids, arg hydration, dedupe, read-only collapse,<br/>deterministic safety net, policy cap, filters, scope, budget hints"]
  Prepare --> Plan["Evidence planning<br/>ContractBoundEvidencePlanner"]
  Plan --> Execute["Execution<br/>ArtifactBoard dependency phases or parallel ToolInvoker"]
  Execute --> Recover["Recovery<br/>only if all results empty, no active_tools, document-grounded"]
  Recover --> Postprocess["Postprocessing<br/>ToolResultProcessor and EnvelopeNormalizer"]
  Postprocess --> Result["ToolStageResult<br/>selection_message, tool_calls, tool_result_messages,<br/>tool metadata, execution_warnings"]

  Select --> ToolLLM["fast LLM bind_tools<br/>tool metadata is source of truth"]
  Plan --> Required["Required evidence skeleton<br/>deterministic from requires/provides/input_contract"]
  Plan --> Optional["Optional evidence path<br/>fast LLM strict JSON then validation"]
  Recover --> AltLLM["fast LLM alternative query generation<br/>JSON array of three alternatives"]

  Required --> Consumer["Consumer tool requires evidence_chunks"]
  Optional --> OptionalConsumer["Consumer tool accepts evidence_chunks optionally"]
  Consumer --> Scope["Trusted scope?<br/>filters.document_id, filters.document_ids, filters.project_id,<br/>or concrete active_focus document id"]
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

  class Prepare,Required,Scope,ProviderNode,Apply,Chunks,Suff,Inject,Result,NoEvidence det;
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
  Registry1 --> AutoDoc["AutoDocumentResolver<br/>deterministic intent classification;<br/>semantic, text, regex document match;<br/>skips when evidence_chunks already supplied"]
  Registry1 --> DocResolver["DocumentResolver<br/>document_id -> full document_text<br/>concatenates chunks up to cap"]
  Registry1 --> MultiDoc["MultiDocumentResolver<br/>document_ids -> document_texts"]
  Registry2 --> AutoDoc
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

  class ACL,ToolDefs,AutoDoc,DocResolver,MultiDoc det;
  class Template,TemplateLLM llm;
  class CE,Transport,Get,Exec,GatewayGet,Catalog,GatewayExec,TE,Router,Native,Other,Registry1,Registry2,HandlerRegistry,DocSearch,Mongo,Result,ToolMessage mcp;
  class Recorder asyncStep;
  class Denied fail;
```

## 5. Post-LLM, LLM Usage Points, Caches, DI, And Degradation

```mermaid
flowchart TD
  Prompt["PromptBuildStep or SemanticCacheContextStep<br/>final_messages"] --> LLMExec["DefaultLLMExecutor<br/>ModelSelector chooses model tier, label, timeout"]
  LLMExec --> Pass1["Pass 1 response text and token usage"]
  Pass1 --> KBDecision{"KB refinement should run?<br/>templates/exemplars/checklists + textual substantial output"}
  KBDecision -- "yes" --> KBExec["DefaultKBRefinementExecutor<br/>refinement LLM, structured JSON, evidence reference, fact validation"]
  KBDecision -- "no" --> GroundInput["Answer text for grounding"]
  KBExec -- "accepted" --> GroundInput
  KBExec -- "parse, validation, timeout, or error" --> KBFailOpen["Return Pass 1<br/>KB_REFINEMENT_* degraded warning"]
  KBFailOpen --> GroundInput

  GroundInput --> Ground["AnswerGroundingStep<br/>deterministic no-IO guard observation"]
  Ground --> Post["PostLLMStep<br/>DefaultPostLLMExecutor schedules background work"]
  Post --> Persist["PersistenceCoordinator<br/>session memory, rolling summary, MongoDB checkpoint"]
  Persist --> SummaryLLM["summarization LLM<br/>compression, rollup, summary cap re-compression"]
  Post --> KBUsage["KB usage tracking to Business Service<br/>bounded warning-only call"]
  Post --> Hooks["PostTurnHookProtocol hooks<br/>eval events and analytics"]
  Post --> Public["PublicResponseStep<br/>response envelope with context_strategy.recipe_name"]

  subgraph LLMs["All runtime LLM call sites"]
    Fast["fast LLM<br/>context plan refinement, tool selection,<br/>optional evidence planning, retrieval recovery alternatives"]
    Synth["synthesis LLM<br/>Pass 1 answer via DefaultLLMExecutor"]
    Strong["strong LLM<br/>available to ModelSelector by execution policy"]
    Refine["refinement LLM<br/>KB Pass 2"]
    Summary["summarization LLM<br/>memory compression and summaries"]
    ToolModel["MCP tool model<br/>TemplateExecutor implementation.model"]
  end

  subgraph Caches["Caching layers"]
    L0["Layer 0 provider prefix cache<br/>automatic through stable message ordering"]
    L1["Layer 1 MCPToolCache<br/>ToolInvoker exact + semantic tool-result cache<br/>skipped when runtime artifacts are injected"]
    L2["Layer 2 response cache<br/>CacheInterceptor Tier 1 exact + Tier 2 session semantic"]
  end

  subgraph DI["DI hierarchy"]
    Core["CoreInfraContainer<br/>config, MongoDB, Redis, session stores,<br/>LLM roles, telemetry"]
    CEC["ContextEngineContainer<br/>shared capability containers"]
    CacheC["CachingContainer"]
    MCPC["MCPServerAdapterContainer"]
    LoadC["ContextLoadingContainer"]
    FusionC["FusionContainer"]
    ModelC["ModelRoutingContainer"]
    QualityC["AnswerQualityContainer"]
    PostC["PostTurnContainer"]
    CQC["ConversationalQueryContainer"]
    SCC["ConversationalSemanticCacheContinuationContainer"]
    SEC["StructuredExtractionContainer"]
  end

  Core --> CEC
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

  Prompt --> L0 --> LLMExec
  Public --> L2Write["schedule_response_cache_write<br/>fire-and-forget after cache miss"]
  L2Write --> L2

  subgraph Failure["Failure and degradation paths"]
    FCache["Cache fails: CACHE_BYPASSED, proceed"]
    FSession["Session memory fails: fallback memory"]
    FKB["KB load fails: proceed without KB"]
    FCross["Cross-session load fails: continue with load error"]
    FRefiner["Plan refinement fails or low confidence: keep deterministic plan"]
    FTool["Tool timeout: ToolMessage error"]
    FLLM["Pass 1 LLM timeout: LLMInvocationError, request fails"]
    FEvidence["Evidence insufficient: block, degrade, or clarify by on_insufficient"]
    FPost["PostLLM fails: logged and swallowed after response"]
  end

  CIRef["CacheInterceptor"] -.-> FCache
  SessionRef["SessionMemoryLoadingStep"] -.-> FSession
  KBLoadRef["KnowledgeBaseLoadingStep"] -.-> FKB
  CrossRef["CrossSessionLoadingStep"] -.-> FCross
  PlanRef["ContextPlanRefinementStep"] -.-> FRefiner
  ToolRef["ToolInvoker or MCP ToolExecutionRunner"] -.-> FTool
  LLMExec -.-> FLLM
  EvidenceRef["ArtifactBoard sufficiency check"] -.-> FEvidence
  Post -.-> FPost

  classDef det fill:#e8f5e9,stroke:#2e7d32,color:#0b3d16;
  classDef llm fill:#fff3e0,stroke:#ef6c00,color:#4a2600;
  classDef cache fill:#e3f2fd,stroke:#1565c0,color:#082b4c;
  classDef asyncStep fill:#eeeeee,stroke:#616161,color:#212121;
  classDef di fill:#f3e5f5,stroke:#8e24aa,color:#3d0f49;
  classDef fail fill:#ffebee,stroke:#c62828,color:#4a0000;

  class Prompt,Pass1,KBDecision,GroundInput,Ground,Public det;
  class LLMExec,KBExec,SummaryLLM,Fast,Synth,Strong,Refine,Summary,ToolModel llm;
  class L0,L1,L2,L2Write cache;
  class Post,Persist,KBUsage,Hooks asyncStep;
  class Core,CEC,CacheC,MCPC,LoadC,FusionC,ModelC,QualityC,PostC,CQC,SCC,SEC di;
  class KBFailOpen,FCache,FSession,FKB,FCross,FRefiner,FTool,FLLM,FEvidence,FPost fail;
```

Legend: green = deterministic, orange = LLM involved, blue = cache, purple = MCP boundary/runtime, gray = fire-and-forget async, red = failure/degradation, violet = DI wiring.
