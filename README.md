# Ippo voice loan demo · Flutter

Ippo, IppoPay's voice loan assistant, as an Android app (iOS isn't set up yet). A live voice call with the Ippo agent; Ippo puts cards on the screen as it talks; the PAN, credit report and bank statement offer are real (LoanPilot, production).

Built only on the published SDKs:

| SDK | Used for |
|---|---|
| [`ippo_agents`](https://pub.dev/packages/ippo_agents) | The voice call, transcripts, Ippo's client tools (`show_step`, `check_pan`, `start_aa`), taps sent as words |
| [`ippo_loanpilot`](https://pub.dev/packages/ippo_loanpilot) | Customer (PAN), credit check, bank statement by Account Aggregator (`lp.aa`, 0.3.0+) or PDF upload, analysis |

## No keys in the app

The app holds no API key. Both SDKs talk through a backend, the way production apps do:

```
Phone (this app)                        Backend (ippo-voice-demo server, holds the keys)
IppoAgents.tokenProvider        →       POST /live/connect   → agent.ippo.one  (ippo_ key)
LoanPilot(baseUrl: backend)     →       /v1/* proxy          → app.ippo.one    (lp_live_ key)
```

The `/v1` proxy only allows the calls this app needs, and it sets the applicant (name, mobile) itself, so the app can't pull anyone else's credit report.

Not in this app yet: **text chat mode**. `startChat` needs an API key in the app, so voice is the only mode.

## Run it

1. Start the backend: the [ippo-voice-demo](https://github.com/ippo-one/ippo-voice-demo) repo with its `.env.local`, then `pnpm dev` (port 5180).
2. Start an Android emulator (or plug in a phone with USB debugging), and forward the port:
   ```bash
   adb reverse tcp:5180 tcp:5180
   ```
3. Run the app:
   ```bash
   flutter pub get
   flutter run
   ```

### In Chrome (best for testing on a Mac)

The Android emulator can't use the Mac's microphone reliably, and Ippo hears its own voice through the laptop
speakers. Chrome has the real mic and its own echo cancelling:

```bash
flutter run -d chrome --web-port 5181 --dart-define=BACKEND_URL=http://localhost:5181
```

`web_dev_config.yaml` proxies `/live/` and `/v1/` from 5181 to the backend on 5180, so the app and the backend share
one origin (no CORS, no `adb reverse`).

Options (`--dart-define`):

| Name | Default | What |
|---|---|---|
| `BACKEND_URL` | `http://localhost:5180` | The backend |
| `IPPO_AGENT_ID` | `1k0oQZbebOGychlKO1imI` | The Ippo agent on agent.ippo.one |
| `HALF_DUPLEX` | `false` | Mic off while Ippo talks (no interrupting). Only for the emulator without headphones |

Every call event is logged by the backend in `logs/live.log`, tagged `[app]`, next to its `[sdk]` and `[lp-proxy]` requests.

## Resume a returning user, and language

Both are set **per call** through the SDK (`ConnectOptions` on `startVoiceCall`, wired in `lib/flow.dart`), and are
driven here by `--dart-define` so you can try them without editing code. All empty by default.

**Resume (skip steps the user already finished):** your app holds what the borrower did before — the platform keeps no
per-user step history — so you pass those facts and Ippo honours them instead of asking twice.

```bash
flutter run --dart-define=FIRST_NAME=Mohan --dart-define=PAN_VERIFIED=true --dart-define=LOAN_AMOUNT=200000
# PAN_VERIFIED=true → Ippo skips the PAN step · LOAN_AMOUNT → it confirms the amount, doesn't re-ask
# BANK_CHOICE=aa|upload → it goes straight to that way of sharing statements
```

**Language (greet and listen/speak in the user's language):**

```bash
flutter run --dart-define=WELCOME="வணக்கம், எவ்வளவு கடன் தேவை?" --dart-define=STT_LANGUAGE=multi --dart-define=TTS_VOICE=simran_en_customer
```

> **Voice id must match the agent's TTS model.** This demo agent uses **`bulbul:v4-flash`**, whose voice ids are
> `<name>_<lang>_<style>`: `simran_en_customer`, `kavya_hi_conversational`, `shubh_enhi_ads`, `ishita_hi_devotional`.
> The short ids (`simran`, `kavya`, `priya`, …) are **`bulbul:v3` only** and silently fail on a v4-flash agent.
> `STT_LANGUAGE=multi` follows the caller's language (Saaras auto-detects); pin a code like `ta` only to force one.

| Name | What |
|---|---|
| `FIRST_NAME`, `PAN_VERIFIED`, `LOAN_AMOUNT`, `BANK_CHOICE` | Resume: facts your app already knows (dynamic variables, sent as strings) |
| `WELCOME`, `STT_LANGUAGE`, `TTS_VOICE` | Language: greeting, listen language (or `multi`), voice (must match the agent's TTS model) |

> **Values only:** the app's client tools (`show_step`, `check_pan`, `start_aa`) return **facts/status only** — the
> agent's prompt (in [`ippo-voice-demo`](https://github.com/ippo-one/ippo-voice-demo), `agent/ippo.mjs`) owns the flow
> and decides the next step. Keeping the flow out of the tool results is the pattern to copy.

## Real data

This is production: the PAN check pulls a real credit report (billable, reused for about 30 days) for the backend's `TEST_NAME` / `TEST_MOBILE`, Account Aggregator sends a real SMS to `TEST_MOBILE`, and the statement is really analysed.
