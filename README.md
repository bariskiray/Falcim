<div align="center">

<img src="assets/branding/icon.png" width="112" alt="Falcım icon" />

# Falcım

**Snap your cup, and let your fortune teller speak to you.**

A mobile app that reads Turkish coffee cups and tarot cards with AI, then
narrates the reading in a real fortune teller's voice. Built end to end with
Flutter + Supabase.

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Supabase](https://img.shields.io/badge/Supabase-Postgres%20%2B%20Edge%20Functions-3FCF8E?logo=supabase&logoColor=white)
![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android-lightgrey)
![i18n](https://img.shields.io/badge/i18n-T%C3%BCrk%C3%A7e%20%7C%20English-orange)

</div>

---

> **Note:** Falcım has not been released on the app stores. This repo is shared
> to showcase the project through its source code and screenshots. The
> screenshots were taken on the iOS Simulator against a local Supabase stack,
> in both English and Turkish.

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/en/01-home.png" width="200" alt="Home screen" /><br/><sub>Choose your fortune teller</sub></td>
    <td align="center"><img src="docs/screenshots/en/02-capture.png" width="200" alt="Cup photos" /><br/><sub>Show your cup</sub></td>
    <td align="center"><img src="docs/screenshots/en/03-tarot.png" width="200" alt="Tarot spread" /><br/><sub>Tarot spread and intention</sub></td>
    <td align="center"><img src="docs/screenshots/en/04-player.png" width="200" alt="Voice player" /><br/><sub>Talking fortune teller with synced captions</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/en/05-reading.png" width="200" alt="Card readings" /><br/><sub>Card-by-card reading</sub></td>
    <td align="center"><img src="docs/screenshots/en/06-history.png" width="200" alt="Past readings" /><br/><sub>Your past readings</sub></td>
    <td align="center"><img src="docs/screenshots/en/07-credits.png" width="200" alt="Credits screen" /><br/><sub>Credits and rewarded ads</sub></td>
    <td align="center"><img src="docs/screenshots/en/08-profile.png" width="200" alt="Profile" /><br/><sub>Profile, language, privacy</sub></td>
  </tr>
</table>

<details>
<summary><b>Türkçe ekranlar (Turkish UI)</b></summary>
<br/>

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-home.png" width="200" alt="Home screen" /><br/><sub>Falcını seç</sub></td>
    <td align="center"><img src="docs/screenshots/02-capture.png" width="200" alt="Cup photos" /><br/><sub>Fincanını göster</sub></td>
    <td align="center"><img src="docs/screenshots/03-tarot.png" width="200" alt="Tarot spread" /><br/><sub>Tarot açılımı ve niyet</sub></td>
    <td align="center"><img src="docs/screenshots/04-player.png" width="200" alt="Voice player" /><br/><sub>Konuşan falcı ve senkron altyazı</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/05-reading.png" width="200" alt="Card readings" /><br/><sub>Kart kart yorum</sub></td>
    <td align="center"><img src="docs/screenshots/06-history.png" width="200" alt="Past readings" /><br/><sub>Geçmiş falların</sub></td>
    <td align="center"><img src="docs/screenshots/07-credits.png" width="200" alt="Credits screen" /><br/><sub>Kredi ve ödüllü reklam</sub></td>
    <td align="center"><img src="docs/screenshots/08-profile.png" width="200" alt="Profile" /><br/><sub>Profil, dil, KVKK</sub></td>
  </tr>
</table>

</details>

## Features

- ☕ **Coffee cup reading:** Photos of the inside of the cup, its side and the
  saucer are sent to a vision-capable language model. The model interprets the
  grounds patterns and writes a personal reading split into sections such as
  love, career and fortune.
- 🃏 **Tarot:** Card of the Day, Three Cards (past / present / future) and a
  Love Spread. Cards are shuffled and each can come up upright or reversed.
  You can optionally write an intention.
- 🔊 **Voice narration:** Premium readings are voiced with ElevenLabs. Thanks to
  character-level timestamps, captions follow the audio sentence by sentence,
  and the fortune teller's avatar comes alive while speaking.
- 🎙️ **Ask your fortune teller:** Push-to-talk questions are transcribed, the
  fortune teller answers with reference to the reading she gave, and the answer
  comes back as audio too.
- 🧙‍♀️ **Multiple fortune tellers:** Each has her own personality, speaking style
  and voice.
- 🌍 **Multilingual:** UI and reading content in Turkish and English. Readings
  are generated and voiced in the user's chosen language.
- 💳 **Monetization:** A free daily written reading, extra readings via rewarded
  ads, and credit packs and subscriptions through RevenueCat.
- 🔐 **Accounts:** The app starts with an anonymous session. Signing in with
  Apple or Google makes the account permanent and keeps credits and readings.
  Account deletion is available inside the app.

## Architecture

```
┌──────────────────────┐        ┌───────────────────────────────────────────┐
│     Flutter app      │        │                 Supabase                  │
│                      │  JWT   │                                           │
│  Riverpod 3          ├───────►│  Edge Functions (Deno / TypeScript)       │
│  go_router           │        │   ├─ read-fortune   → image + LLM reading │
│  just_audio / record │        │   ├─ read-tarot     → spread + LLM reading│
│  gen-l10n (tr / en)  │        │   ├─ ask-question   → STT → LLM → TTS     │
│                      │        │   ├─ revenuecat-webhook · admob-ssv       │
│                      │        │   ├─ delete-account · purge-old-media     │
│                      │◄───────┤                                           │
│                      │  RLS   │  Postgres (RLS + security definer RPC)    │
│                      │        │  Storage: fincan-photos · fal-audio       │
└──────────────────────┘        └───────────────────────────────────────────┘
```

**Key engineering decisions**

- **Credit integrity lives on the server.** The client can't write credits
  directly. Spending, refunds, the daily free reading and transfers go through
  `security definer` Postgres functions, atomically, and are recorded in a
  `credit_ledger`. If generating a reading fails, the credit is refunded
  automatically.
- **Purchases and ad rewards are verified.** The RevenueCat webhook is checked
  via its authorization header, and AdMob rewards via Google's signed SSV
  callback. The client saying "I earned a reward" is never trusted.
- **Row Level Security (RLS).** Every table and storage bucket is open only to
  its owner. Cross-user access is covered by tests.
- **Content safety.** The fortune teller prompt includes rules such as no
  medical, legal or financial advice and no definitive predictions. Generated
  text also passes through an output filter (`output_guard`). A red-team script
  asks the model trick questions and scores the answers.
- **Privacy.** Cup photos and audio recordings are deleted by a scheduled
  function once their retention period (30 days by default) expires. Deleting
  an account removes all of its data.

## Tech Stack

| Layer | Used |
|---|---|
| Mobile | Flutter, Riverpod 3, go_router, just_audio, record, image_picker, flutter_animate, google_fonts |
| Backend | Supabase: Postgres, Auth (anonymous + Apple + Google), Storage, Edge Functions (Deno) |
| AI | Claude (image understanding + reading text), ElevenLabs (TTS and STT) |
| Revenue | RevenueCat (credit packs / subscription), Google AdMob (rewarded ads + SSV) |
| Quality | Flutter widget tests, Deno unit tests, SQL tests, end-to-end and red-team scripts |

## Project Structure

```
lib/
  core/          theme, router, environment config, repositories, models
  features/      onboarding · home · capture · tarot · reading · history
                 paywall · profile · auth · splash
  l10n/          ARB files (tr, en)
supabase/
  migrations/    schema, RLS, credit functions, buckets, seed
  functions/     edge functions and shared modules (_shared)
  tests/         SQL tests
scripts/         end-to-end and red-team test scripts (Deno)
test/            Flutter tests
```

## Running Locally

Requirements: Flutter 3.41+, Docker, [Supabase CLI](https://supabase.com/docs/guides/cli),
Xcode or Android Studio.

```bash
# 1. Create env files from the examples and fill in your own keys
cp .env.example .env
cp supabase/functions/.env.example supabase/functions/.env

# 2. Start the local Supabase stack (migrations and seed are applied automatically)
supabase start
supabase functions serve --env-file supabase/functions/.env

# 3. Run the app (connects to local Supabase by default)
flutter pub get
flutter run
```

For production, all values are passed at build time via `--dart-define`.
No secret keys are embedded in the source code:

```bash
flutter run \
  --dart-define=SUPABASE_URL=... \
  --dart-define=SUPABASE_ANON_KEY=... \
  --dart-define=REVENUECAT_APPLE_KEY=... \
  --dart-define=REVENUECAT_GOOGLE_KEY=...
```

> The AdMob IDs in the repo are Google's public **test** IDs. The key in
> `env.dart` is the Supabase CLI's **local** default key, which is the same on
> every install.

## Tests

```bash
flutter test                                   # widget and model tests
deno test supabase/functions/_shared/          # output filter unit tests
deno run -A scripts/test_detailed.ts           # credit flow and cross-user security (needs the local stack)
deno run -A scripts/redteam_guardrails.ts      # content safety red-team sweep
```

## Disclaimer

Falcım is for entertainment only. Readings are generated by AI and are not a
substitute for professional medical, legal, financial or any other advice.

The tarot images come from the public domain Rider–Waite–Smith (1909) deck.
See [`assets/tarot/README.md`](assets/tarot/README.md) for details.

## License

© bariskiray. All rights reserved. The code is shared for review and portfolio
purposes.
