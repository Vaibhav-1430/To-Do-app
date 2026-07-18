# Changelog

All notable changes to HoneyDo. Format loosely follows
[Keep a Changelog](https://keepachangelog.com/).

## [6.0.0] — Production platform layer

### Added
- **External integration layer** (`lib/integrations/`): uniform `Integration`
  interface (connect/disconnect/authenticate/refreshToken/execute/status) +
  registry. Gmail, Google Calendar, Google Drive, GitHub, Notion, Webhooks.
  Deep-link + AI-content actions work today; OAuth calls are credential-gated
  extension points.
- **MCP connector** abstraction + placeholder (ready for future MCP servers).
- **Sync engine**: offline-first `SyncManager` (incremental pull, conflict
  resolution, retry queue, version tracking) over a `LocalCache` interface.
- **Real Hive-backed task cache** for offline persistence.
- **Observability**: injectable `Logger`, `Metrics`, `CrashReporter`,
  `PerformanceMonitor`.
- **Security**: `SecureStore` (flutter_secure_storage) for tokens/keys.
- **Roles**: `Role` + `RoleContext` (User/Premium/Admin/Developer, future-ready).
- **AI Model Manager**: config-driven provider switching.
- **Data export**: JSON / Markdown / CSV / PDF.
- **Settings hub** screen + `SettingsProvider`.
- `PlatformServices` composition root; 24 new tests.

### Notes
- State management remains **Provider** (Riverpod migration intentionally
  skipped to avoid breaking Phases 1–5 — see README).

## [5.0.0] — Autonomous workflow platform
- Master orchestrator, background observer, decision engine, recommendation +
  learning system, dependencies (auto-unlock), recurrence, task breakdown,
  workflow engine, execution queue, productivity score, weekly/monthly AI
  review, execution history. Provider layer + AI Review screen.

## [4.0.0] — AI executor
- 7 real executor agents (Messaging, Email, Coding, Study, Research, Document,
  Planner) with real outputs, device deep links, file/PDF export, local
  notifications. Background execution manager. Execution Center screen.

## [3.0.0] — Real AI brain (Groq)
- Provider-agnostic `LlmClient`, real `GroqClient`, repository pattern
  (Groq/Fallback/Composite), prompt engine, response parser, conversation
  memory, response cache, context builder. AI Chat + NL task creation.

## [2.0.0] — AI architecture
- Understanding pipeline, classifiers, 12 agents, agent router, execution
  engine, permission system, reminder engine, AI memory. Provider wiring.

## [1.0.0] — Premium redesign
- Dark honey-gold design system, glassmorphism, animations. Dashboard, Tasks,
  Analytics, task detail, add/edit, auth. Extended Task model.
