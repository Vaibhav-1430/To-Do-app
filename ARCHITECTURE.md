# HoneyDo Architecture

HoneyDo is layered so each concern is independently testable and replaceable.
State management is **Provider**; the AI and platform layers are pure Dart
behind interfaces, wired at two composition roots.

## Layers (high → low)

```
┌─────────────────────────────────────────────────────────────┐
│ UI (screens/, widgets/, theme/)                             │  Flutter + Provider
├─────────────────────────────────────────────────────────────┤
│ State (providers/)                                          │  ChangeNotifier
│   TaskProvider · AiProvider · AiChatProvider ·             │
│   ExecutionProvider · AutonomyProvider · SettingsProvider   │
├─────────────────────────────────────────────────────────────┤
│ Composition roots                                          │
│   AiCore  ·  PlatformServices                              │  Dependency injection
├───────────────────────────────┬─────────────────────────────┤
│ AI layer (lib/ai/)            │ Platform layer (lib/core/,   │
│                               │ lib/integrations/)           │
│  understanding pipeline       │  observability               │
│  classifiers / intent         │  security (SecureStore)      │
│  agents + execution agents    │  sync + local cache (Hive)   │
│  execution engine + reminders │  integrations + MCP          │
│  orchestrator + observer      │  roles · model manager       │
│  decision + recommendation    │  data export                 │
│  memory · workflows           │                              │
├───────────────────────────────┴─────────────────────────────┤
│ Providers of truth: Firestore · Hive cache · Groq API      │
└─────────────────────────────────────────────────────────────┘
```

## Component diagram (AI layer)

```
Task ──▶ TaskUnderstandingPipeline
             │ Analyze → Classify → Intent → Route → Plan
             ▼
        AiTaskMetadata (category, agent, plan, permission)
             │
   ┌─────────┴──────────┐
   ▼                    ▼
AgentRouter        MasterOrchestrator ──▶ ExecutionEngine ──▶ Agent.execute()
   │                    │                        │
   ▼                    ▼                        ▼
BaseAgent          WorkflowRunner          PermissionPolicy (gate)
(12 agents)                                      │
                                                 ▼
                                          ExecutionReport ──▶ ExecutionHistory
```

## Sequence: autonomous execution

```
BackgroundObserver.tick()
  └─ for each task: DecisionEngine.decide()
       ├─ remind      → NotificationService.show()
       ├─ recommend   → RecommendationEngine.add()
       ├─ reschedule  → persist new time + notify
       └─ execute (Auto only)
            └─ ExecutionQueue.enqueue()
                 └─ MasterOrchestrator.run()
                      └─ ExecutionEngine.attempt()   ← PermissionPolicy re-checks
                           └─ Agent.execute()        → ExecutionReport
```

## Sequence: AI request (grounded)

```
UI ─▶ AIService.chat()
        └─ buildContext()  ← tasks + streak + memory + score + recommendations
             └─ AIRepository (CompositeRepository)
                  ├─ GroqRepository ─▶ GroqClient ─▶ Groq API   (primary)
                  └─ FallbackRepository                          (offline)
```

## Sequence: sync (offline-first)

```
SyncManager.sync()
  ├─ remote.pull(since: cursor)        incremental
  │    └─ merge into LocalCache (Hive)  · conflict → last-write-wins
  └─ cache.dirtyRecords()
       └─ remote.push()                 · failure → retry queue (stays dirty)
```

## Key contracts (swap points)

| Interface | Purpose | Implementations |
|-----------|---------|-----------------|
| `LlmClient` | LLM transport | `GroqClient` · (future OpenAI/Gemini/Claude) |
| `AIRepository` | AI capability surface | Groq · Fallback · Composite |
| `BaseAgent` | An agent | 12 agents incl. 7 executors |
| `Integration` | External service | Gmail · Calendar · Drive · GitHub · Notion · Webhooks |
| `McpConnector` | MCP server | Placeholder (ready for real) |
| `LocalCache` | Offline store | `HiveCache` · `InMemoryCache` |
| `SyncRemote` | Cloud side of sync | Firestore-backed / fake |
| `SecureStore` | Encrypted secrets | `FlutterSecureStore` · in-memory |
| `Logger` / `Metrics` / `CrashReporter` | Observability | console/in-memory + no-op |
| `AIRepository` selection | Provider switch | `ModelManager` |

## Design principles

- **SOLID** — single-responsibility classes; new agents/integrations/providers
  plug in via registries (open/closed).
- **Dependency injection** — no globals reached inside logic; everything is
  passed through `AiCore` / `PlatformServices`.
- **Repository pattern** — persistence (Firestore, Hive, secure storage) sits
  behind interfaces; business code never imports the backend directly.
- **Technical honesty** — no faked external actions; credential-gated calls
  report `needsCredentials`, and the boundaries are documented.
