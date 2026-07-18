# Contributing to HoneyDo

Thanks for helping build HoneyDo. This guide covers the conventions that keep
the codebase modular and honest.

## Getting set up

```bash
flutter pub get
cp .env.example .env     # optional: add GROQ_API_KEY
flutter analyze          # must be 0 issues
flutter test             # must be green
```

## Ground rules

1. **Keep it honest.** Never fake an external action or an AI response. If a
   feature needs credentials, return `IntegrationResult.needsCredentials` (or
   an offline fallback) and mark the boundary with a clear comment.
2. **Depend on interfaces, not implementations.** Business logic takes a
   `LlmClient` / `AIRepository` / `Integration` / `LocalCache` / `SecureStore`,
   never a concrete backend. Wire concretes only at `AiCore` /
   `PlatformServices`.
3. **State is Provider.** Add UI state as a `ChangeNotifier` provider,
   consistent with the existing ones. Do not introduce a second state library.
4. **No UI redesign without cause.** The design system lives in
   `lib/theme/app_theme.dart`; reuse its tokens (`AppColors`, `AppSpacing`,
   `AppRadius`) and shared widgets.
5. **Test the logic you add.** Pure engines (decisions, sync, export, agents)
   must have unit tests with fakes — no network in tests.

## Adding things

### A new agent
Implement `BaseAgent` (or extend `ExecutionAgent` for real outputs), then
register it in `AiCore`. The router, engine, reminders and reports pick it up
automatically.

### A new integration
Implement `Integration` (or extend `OAuthIntegration`), then register it in
`PlatformServices`. It appears in Settings and the registry with no other
changes.

### A new AI provider
Implement `LlmClient` (providers are OpenAI-compatible), wrap it like
`GroqRepository`, and add it to `ModelManager`. Selecting it is then pure
configuration.

## Commit style
- Keep commits focused; run `flutter analyze` + `flutter test` before pushing.
- Match the surrounding code's style, naming and comment density.

## Project docs
- `ARCHITECTURE.md` — layers, component/sequence diagrams, swap points.
- `AI_SETUP.md` — AI + integration configuration.
- `CHANGELOG.md` — per-phase history.
