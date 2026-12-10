/// Where the app finds its backend and which agent it calls. Neither is a secret: the API keys live only on
/// the backend (the ippo-voice-demo dev server). Override at build time, e.g.
/// `flutter run --dart-define=BACKEND_URL=http://localhost:5180`.
library;

/// The ippo-voice-demo server. On an emulator or a USB phone, `adb reverse tcp:5180 tcp:5180` makes the
/// computer's localhost:5180 reachable as the phone's localhost:5180.
const backendUrl = String.fromEnvironment('BACKEND_URL', defaultValue: 'http://localhost:5180');

/// The Ippo agent on agent.ippo.one (created by `pnpm agent:setup` in ippo-voice-demo).
const agentId = String.fromEnvironment('IPPO_AGENT_ID', defaultValue: '1k0oQZbebOGychlKO1imI');

/// Turn the mic off while Ippo talks (no interrupting Ippo). For the emulator and laptop speakers, where Ippo's
/// voice comes back through the computer's mic and is heard as the applicant; a phone's echo cancellation doesn't
/// need it. `flutter run --dart-define=HALF_DUPLEX=true`
const halfDuplex = bool.fromEnvironment('HALF_DUPLEX');

// ── Resume a returning user (optional — the SDK's dynamic variables) ────────────────────────────────
// YOUR app owns "what this borrower already finished"; the platform keeps no per-user step history. Pass the
// facts you already have and Ippo honours them (see the agent prompt), so it never asks twice. All empty by
// default, so a fresh call asks everything. The agent reads these as {{first_name}}, {{pan_verified}}, etc.
// Try: flutter run --dart-define=FIRST_NAME=Mohan --dart-define=PAN_VERIFIED=true --dart-define=LOAN_AMOUNT=200000
const firstName = String.fromEnvironment('FIRST_NAME');
const panVerified = bool.fromEnvironment('PAN_VERIFIED'); // PAN already verified earlier → skip the PAN step
const loanAmount = String.fromEnvironment('LOAN_AMOUNT'); // a rupee number, e.g. 200000 → confirm, don't re-ask
const bankChoice = String.fromEnvironment('BANK_CHOICE'); // 'aa' | 'upload' → go straight to that way of sharing

// ── Language: greet and speak in the user's language (optional — the SDK's assistantOverride) ────────
// Set per call. Empty = the agent's default. ttsVoice is needed for a non-English greeting.
// Try: --dart-define=WELCOME="வணக்கம், எவ்வளவு கடன் தேவை?" --dart-define=STT_LANGUAGE=multi --dart-define=TTS_VOICE=simran_en_customer
const welcomeMessage = String.fromEnvironment('WELCOME'); // the greeting text, any language
const sttLanguage = String.fromEnvironment('STT_LANGUAGE'); // en, hi, ta, te, kn, ml, bn, … or 'multi' to follow the user
// IMPORTANT: the voice id must belong to the agent's TTS model. This demo agent uses bulbul:v4-flash, whose ids are
// <name>_<lang>_<style>: simran_en_customer, kavya_hi_conversational, shubh_enhi_ads, ishita_hi_devotional.
// The short ids (simran, kavya, priya, …) are bulbul:v3 only and will NOT work on a v4-flash agent.
const ttsVoice = String.fromEnvironment('TTS_VOICE'); // e.g. simran_en_customer (bulbul:v4-flash)
