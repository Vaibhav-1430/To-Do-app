# HoneyDo 🍯

An **AI-powered personal execution platform** built with Flutter + Firebase.
HoneyDo doesn't just store tasks — it understands them, plans them, executes
eligible ones through specialized agents (with your permission), learns from
your habits, and proactively runs your day.

> Dark, premium UI · honey-gold accent · real Groq AI brain · autonomous
> workflow engine · production platform layer (sync, integrations, security,
> observability).

---

## Highlights

| Area | What it does |
|------|--------------|
| **Premium UI** | Dark `#0A0A0A` theme, honey-gold accent, glassmorphism, animations, custom widgets. |
| **AI brain** | Real Groq (Llama 3.3) with offline heuristic fallback. Grounded chat, planning, summaries, NL task creation. |
| **Multi-agent execution** | 12 agents; 7 real executors that draft messages/emails, generate code, study plans, research & docs, and open the right app or save real files. |
| **Autonomy** | Background observer + decision engine → proactive reminders, reschedules, recommendations. Dependencies, recurrence, task breakdown, workflows. |
| **Platform** | Offline-first Hive cache + sync engine, external-integration layer (Gmail/Calendar/Drive/GitHub/Notion + MCP), secure storage, observability, roles, data export. |

## Quick start

```bash
flutter pub get
cp .env.example .env      # add your Groq key (optional — offline works too)
flutter run
```

The AI brain activates when `GROQ_API_KEY` is set. See **[AI_SETUP.md](AI_SETUP.md)**
for the full AI/integration configuration guide.

## What's real vs. what needs credentials

HoneyDo is **technically honest** — it never fakes external actions.

- ✅ **Fully implemented:** the entire UI, task CRUD + Firestore, the AI brain
  (with key), all 7 executor agents, autonomy engines, offline Hive cache,
  sync engine, data export, observability, security storage, settings.
- 🔑 **Needs your credentials:** OAuth-gated integration calls (reading Gmail
  labels, writing Calendar/Drive/Notion, GitHub push). The architecture,
  secure token storage and status reporting are complete; the token exchange
  is a clearly-marked extension point. Deep-link actions (email/calendar
  drafts) and AI content generation for integrations work **now**.
- 🧭 **Future extension points:** additional AI providers (OpenAI/Gemini/Claude
  — implement one `LlmClient`), live MCP servers, OS-level background jobs.

## Architecture

See **[ARCHITECTURE.md](ARCHITECTURE.md)** for the full picture. In short:

```
lib/
  ai/            # AI brain: pipeline, agents, execution, orchestrator, ...
  integrations/  # Gmail, Calendar, Drive, GitHub, Notion, MCP, webhooks
  core/          # Platform: observability, security, sync/cache, roles, export
  providers/     # Provider (ChangeNotifier) state
  screens/ widgets/ theme/   # Premium UI + design system
  models/  services/
```

Everything is built on **SOLID + clean architecture + dependency injection +
the repository pattern**. Two composition roots wire concrete implementations:
`AiCore` (AI layer) and `PlatformServices` (production platform). State
management is **Provider** throughout.

## Testing

```bash
flutter analyze   # 0 issues
flutter test      # 72 tests
```

Covers classifiers, the understanding pipeline, permissions, execution
engine, reminders, memory, the Groq repository (with a fake client), the
autonomy engines (decisions, dependencies, recurrence, workflows, queue,
productivity score), and the platform layer (integrations, MCP, sync
conflict/retry, cache, export, observability, roles).

## License

MIT — see [LICENSE](LICENSE).
