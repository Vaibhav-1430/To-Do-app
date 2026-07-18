# HoneyDo — AI Brain (Groq) Setup

HoneyDo's AI layer runs on the **Groq API**. Without a key, the app still
works fully in **offline mode** (heuristic classification, offline plans); the
chat assistant will tell the user a key is needed. With a key, every AI
response comes from the real model.

## 1. Get a key

Create a free key at <https://console.groq.com/keys>.

## 2. Configure `.env`

The repo ships a git-ignored `.env` (and a tracked `.env.example` template).
Open `.env` and paste your key:

```env
GROQ_API_KEY=gsk_your_real_key_here
# Optional model override (defaults to llama-3.3-70b-versatile):
# GROQ_MODEL=llama-3.3-70b-versatile
```

`.env` is listed in `.gitignore` and registered as a Flutter asset in
`pubspec.yaml`. **Never commit the real key.**

## 3. Run

```bash
flutter pub get
flutter run
```

On launch, `AiEnv.load()` reads `.env`. If the key is present, the app wires
the **Groq-powered** classifier, planner, summarizer and chat. If not, it
falls back to the offline pipeline automatically.

## What the AI does

| Feature | Where | Real Groq call |
|---|---|---|
| Task understanding (category/intent/priority/duration/agent/reasoning) | on task create/edit | yes (via pipeline) |
| Natural-language task creation | "Create with AI" box in the add-task sheet | yes |
| Daily planning ("Plan my day") | AI Assistant chat | yes |
| Task summary (5-part) | `AIService.summarize` | yes |
| Smart reminders | reminder engine hook | yes |
| Grounded chat (plan, coach, review, study, coding) | AI Assistant (drawer) | yes |

Every response is tagged with its source (`groq` / `cache` / `fallback`) so
the UI can be honest about whether the real model answered.

## AI Executors (Phase 4)

Eligible tasks can be **executed** by specialized agents (drawer → Execution
Center), always respecting the task's execution permission
(Manual / Ask every time / Auto / Never).

| Agent | Real action | Needs confirmation |
|---|---|---|
| Messaging | Drafts wording, opens WhatsApp prefilled | yes (you send) |
| Email | Generates subject+body, opens mail client | yes (you send) |
| Coding | Generates explanation+solution, saves a code file | yes (you review) |
| Study | Roadmap + revision plan + quiz, saved as notes | no |
| Research | Structured summary + key points, saved as notes | no |
| Document | Drafts markdown, exports PDF-ready + PDF file | yes (you review) |
| Planner | Reorders the day, breaks, workload balance | no |

Platform-honest by design: Flutter can't silently send a WhatsApp/email or
submit code to a judge, so those agents **prepare content and open the right
app**, then you confirm — recorded in a verifiable Execution Report.

**Device permissions (Android):** notifications need the POST_NOTIFICATIONS
permission (requested at runtime on Android 13+). Deep links (WhatsApp/SMS/
mailto) are declared in `AndroidManifest.xml` `<queries>`. Generated files
land in the app documents dir under `honeydo_outputs/`.

Content generation uses the same Groq brain (offline → template fallback), so
executions are genuinely intelligent when a key is present.

## Autonomous Workflow Platform (Phase 5)

HoneyDo proactively observes tasks and decides what should happen next. The
`BackgroundObserver` runs on a timer, the `DecisionEngine` returns structured
decisions (remind / delay / execute / reschedule / recommend / escalate /
ask), and the `MasterOrchestrator` coordinates the existing
planner → router → execution → verification → report → analytics pipeline.
Agents never talk to each other — everything flows through the orchestrator and
the router.

**Security:** the observer only ever *enqueues* execution for tasks whose
permission is **Auto Execute**; everything else asks or escalates. The
execution engine still enforces the permission independently, so there is no
path to a sensitive action without consent.

### Fully implemented (working end-to-end, test-covered)
- **Decision engine** — deterministic rules, 6 tests.
- **Dependency system** — `dependsOn` + auto-unlock when prerequisites
  complete; topological ordering.
- **Recurring tasks** — next instance regenerated automatically on completion.
- **Task breakdown** — AI-generated subtasks, chained by dependency
  (`TaskProvider.breakDownTask`).
- **Workflow engine** — ordered steps, trigger registry; the "on completion"
  workflow (summary → archive → notify → analytics) is registered and fires.
- **Execution queue** — priorities, retry, pause/resume/cancel.
- **Productivity score** — 6 explained factors.
- **Weekly / monthly AI review** — real data (best/worst day, trends,
  category breakdown).
- **Recommendation + learning** — history, de-dup, accept/reject feedback
  that suppresses rejected recommendation kinds.
- **Execution history** — provider, duration, retries, timestamp
  (token usage field present; populated when the provider reports it).
- **Enriched context builder** — every AI request now also sees the
  productivity score + recent recommendations.

### Framework for future expansion (architecture in place, not fully wired)
- **True OS-level background execution** — Android/iOS restrict background
  work. Today the observer/queue run while the app is alive (timer-driven) and
  surface via local notifications + user-confirmed actions. A production build
  would add WorkManager / BGTaskScheduler behind the same interfaces.
- **Token accounting** — `LlmResponse` carries usage; it is not yet threaded
  through every repository call into history (the field exists).
- **Additional workflows** — the registry supports unlimited workflows;
  only the completion workflow ships by default.

## Architecture (future-ready)

The provider is swappable. Business logic depends only on:

- `AIRepository` (the capability surface), and
- `LlmClient` (the provider transport).

To switch **Groq → OpenAI / Claude / Gemini**, implement a new `LlmClient`
(they're all OpenAI-compatible chat completions) and wire it in
`AiCore._production()`. **No other code changes.**

## Security notes

- The key lives only in `.env` (git-ignored) and is read once by `AiEnv`.
- It is placed only in the `Authorization` header — never logged, never put
  in exception messages, never serialized.
- Network/parse errors surface typed `LlmException`s with no secret content.
