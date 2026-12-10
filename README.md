# Noor AI

Noor AI is an offline-first Flutter app for Qur’an reading, verified recitation, Tajweed study and Hifz (memorisation) tracking. AI is used **only** for bounded study-planning and quiz guidance; it never produces Qur’anic text or religious rulings.

Targets: **iOS, Android and web**. State management: **Provider only** (single approach; no Riverpod/BLoC mix). Persistence: **Firebase Auth + Cloud Firestore with native offline persistence**; the verified Qur’an dataset is bundled as an asset. LLM calls are direct Dart HTTP calls to any OpenAI-compatible chat-completions endpoint — no separate backend or database.

## Contents

- `lib/data/` — typed models, Firebase/LLM data sources, repository implementations
- `lib/domain/` — repository interfaces, entities, scheduling/prompt/parsing services
- `lib/state/` — Provider `ChangeNotifier` controllers
- `lib/presentation/` — screens and reusable widgets
- `assets/quran/` — verified, bundled Qur’an text, metadata and Tajweed annotation samples
- `assets/seed/` — Tajweed rules, lessons and vetted sample quizzes
- `scripts/fetch_seed_data.mjs` — regenerates the verified dataset from AlQuran Cloud
- `firestore.rules`, `firebase.json`, `firestore.indexes.json` — security rules and Firebase config
- `.env.example` — configuration template (copy locally; never commit a filled copy)

## Quick start (no credentials)

```powershell
flutter pub get
flutter run -d chrome
# or, with a connected device/emulator:
flutter run
```

With no Firebase config the app opens in **offline demo mode** using a seeded in-memory repository (`lib/data/sources/in_memory_study_data_source.dart`) and the bundled Qur’an dataset. The AI companion uses its deterministic local planner; no network calls are made.

## Firebase setup

1. Create a Firebase project and register Android (`com.noorai.noor_ai`), iOS (`com.noorai.noorAi`) and web apps. Add the generated `google-services.json` / `GoogleService-Info.plist` to the platform folders locally (they are gitignored).
2. Enable **Authentication → Sign-in Method → Email/Password** and **Anonymous**.
3. Create a **Cloud Firestore** database. Deploy the included rules:

   ```powershell
   firebase login
   firebase deploy --only firestore:rules
   ```

   The rules in `firestore.rules` restrict every collection to documents whose `uid` equals `request.auth.uid`; cross-user reads/writes are denied. Collections: `users`, `bookmarks`, `readingProgress`, `tajweedProgress`, `hifzPlans`, `memorizedVerses`, `revisionLogs`, `aiPlans`, `quizzes`.
4. Copy `.env.example` to `.env`, fill the Firebase client values, then run with:

   ```powershell
   flutter run -d chrome --dart-define-from-file=.env
   ```

   Individual `--dart-define=KEY=value` flags work too. No secrets are committed. Native Firestore persistence is enabled in `FirestoreStudyDataSource.configurePersistence`; web uses the browser’s own cache (the native `persistenceEnabled` setting is not available there).

## LLM configuration

The companion calls `{NOOR_LLM_BASE_URL}/chat/completions` directly with `Authorization: Bearer <key>`, `response_format: json_object`, configurable model, max tokens, temperature, timeout and retry/backoff. Defaults are in `.env.example`:

```powershell
NOOR_LLM_BASE_URL=https://api.openai.com/v1
NOOR_LLM_MODEL=gpt-4o-mini
NOOR_LLM_API_KEY=your-local-key
NOOR_LLM_MAX_TOKENS=700
NOOR_LLM_TEMPERATURE=0.2
NOOR_LLM_TIMEOUT_SECONDS=12
NOOR_LLM_MAX_RETRIES=2
NOOR_LLM_MAX_TOKENS_FIELD=max_tokens
```

Some providers use `max_completion_tokens`; set `NOOR_LLM_MAX_TOKENS_FIELD` accordingly. Versioned prompt templates live in `lib/domain/services/prompt_builder.dart`. Responses are parsed into typed Dart models with strict length/range validation; any Arabic script in a generated plan is rejected as a defence-in-depth measure. If the LLM is unconfigured, times out or fails, the repository first reuses a cached Firestore plan and otherwise generates a deterministic local plan from real progress metadata. The UI labels the source (`LLM`, `CACHE`, `LOCAL`).

## Supabase storage (avatars and recitations)

Firebase remains the identity and database layer. Supabase is used **only** for two user-media buckets, avoiding Firebase Storage costs:

- `avatars` — public read, owner-only write (`<uid>/avatar.img`)
- `recitations` — private (`<uid>/recitation_*.m4a`), read through 5-minute signed URLs

Setup:

1. Create a Supabase project.
2. Run `supabase/migrations/001_storage_buckets.sql` in the Supabase SQL editor (or `supabase db push`). It creates the buckets and row-level policies that scope every object to `<auth.uid()>/`.
3. Enable **Authentication → Providers → Anonymous Sign-Ins** (the app signs in anonymously to Supabase to obtain a stable owner id for RLS).
4. Copy `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` (`sb_publishable_…`; legacy anon keys also work via `SUPABASE_ANON_KEY`) plus optional bucket names into `.env`, and pass `--dart-define-from-file=.env` as before. Leaving them empty disables the media UI with a clear notice.

Profile photos are picked from the gallery from the Home avatar button. Recitations are recorded from **My recitations** (Home chip or Tajweed mic button) on iOS/Android; the web build deliberately disables recording because microphone capture is platform-specific. Recordings are private practice audio — they are never sent to the LLM and are not used as Qur’anic source text.

> **Identity note:** the Supabase anonymous user is tied to the installed app session, so media follows the device rather than the Firebase account. Syncing media across devices requires linking Supabase Auth to the Firebase account (future work).

## Verified Qur’an data and attribution

`node scripts/fetch_seed_data.mjs` downloads and commits the bundled dataset from **AlQuran Cloud** (an Islamic Network service, <https://alquran.cloud/api>, <https://alquran.cloud/terms-and-conditions>). The checked-in JSON is what the app reads at runtime, so reading works offline and no LLM is ever asked for Qur’anic text.

- Arabic text: `quran-uthmani` edition (Uthmani text curated by Tanzil.net / Quran Academy). AlQuran Cloud permits use, storage and display of the text; credit is given here and in-app under “Verified data sources”.
- English meanings: `en.sahih` edition — **Saheeh International**; translation copyright belongs to the translator and is credited here.
- Transliteration: `en.transliteration` edition from AlQuran Cloud, credited here.
- Tajweed colour markup: `quran-tajweed` edition; marker codes and colour meanings follow the [AlQuran Cloud Tajweed guide](https://alquran.cloud/tajweed-guide).
- Recitation audio: streamed from `https://cdn.islamic.network/quran/audio/128/ar.alafasy/{globalAyahNumber}.mp3` — **Mishary Rashid Alafasy**. Audio is streamed for personal/educational use; recitation copyright remains with the reciter. No audio is generated, recorded or redistributed by this app.

The Qur’an text is kept exactly as supplied (diacritics and Uthmani spelling preserved). Translations and recitations are human-produced, credited sources — never model output.

## AI safety

A visible disclaimer appears on Home and the Study companion, and in prompt templates:

> AI guidance is for study planning, pacing and Tajweed practice only. It is not a fatwa, tafsir or religious ruling. For religious questions, consult a qualified scholar.

`lib/core/ai_safety.dart` blocks requests for rulings/fatwa/tafsir and requests to write, translate or reconstruct verses **before** any HTTP call. The system prompt repeats these prohibitions and requires JSON-only study-planning output. Prompts contain only progress metadata (counts, surah numbers, rule IDs) — never Qur’anic text. Tests cover refusal behaviour and prompt constraints.

## Tests and validation

```powershell
flutter analyze
flutter test
```

Tests cover:

- revision scheduling (intervals, recall reset, daily queue ordering, streaks)
- strict structured quiz JSON parsing (including malformed input)
- AI prompt safety constraints and absence of scripture in prompt context
- widget-level reading flow (Arabic RTL text, bookmark toggle, last-read save)
- media path conventions for Supabase buckets (owner-scoped, filesystem-safe names)

## Seeded demo dataset

`InMemoryStudyDataSource.loadDemoSeed()` loads a small demo profile with a bookmark, last-read position, one Hifz plan, a memorised verse, revision history and Tajweed progress. It is used automatically when Firebase is absent. Run `node scripts/fetch_seed_data.mjs` to refresh the verified Qur’an/Tajweed assets; edit `assets/seed/tajweed_seed.json` to adjust the educational rule lessons and sample quizzes.

## Known limitations

- Recitation audio requires internet access to the AlQuran Cloud CDN; reading text, translations, transliteration and Tajweed annotations remain fully offline.
- Firestore’s native persistent cache works on iOS/Android; web relies on the browser cache.
- A real LLM plan requires a configured compatible endpoint and key; otherwise the labelled offline planner/cached plan is used.
- AI quizzes are short study questions about rule descriptions, not religious verdicts or tafsir.
