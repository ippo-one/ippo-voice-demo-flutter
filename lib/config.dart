/// Where the app finds its backend and which agent it calls. Neither is a secret: the API keys live only on
/// the backend (the ippo-voice-demo dev server). Override at build time, e.g.
/// `flutter run --dart-define=BACKEND_URL=http://localhost:5180`.
library;

/// The ippo-voice-demo server. On an emulator or a USB phone, `adb reverse tcp:5180 tcp:5180` makes the
/// computer's localhost:5180 reachable as the phone's localhost:5180.
// const backendUrl = String.fromEnvironment('BACKEND_URL', defaultValue: 'http://localhost:5180');
const backendUrl = String.fromEnvironment('BACKEND_URL', defaultValue: 'http://192.168.0.27:5180');

/// The Ippo agent on agent.ippo.one (created by `pnpm agent:setup` in ippo-voice-demo).
// const agentId = String.fromEnvironment('IPPO_AGENT_ID', defaultValue: '1k0oQZbebOGychlKO1imI');
const agentId = String.fromEnvironment('IPPO_AGENT_ID', defaultValue: 'ape55mqTLAejdGOkdNYiX');

/// Agents API host. Direct connect skips the demo `/live/connect` proxy.
const agentsBaseUrl = String.fromEnvironment('AGENTS_BASE_URL', defaultValue: 'https://agent.ippo.one');

/// DEV ONLY: agents API key in the app. Prefer `--dart-define=IPPO_AGENTS_API_KEY=ippo_…` and rotate
/// if this default was ever shared. Do not ship a release build with a live key embedded.
const agentsApiKey = String.fromEnvironment(
  'IPPO_AGENTS_API_KEY',
  defaultValue: 'ippo_98ff532121847881685e3941edf1c01d1feafea33382a11c',
);

/// Turn the mic off while Ippo talks (no interrupting Ippo). For the emulator and laptop speakers, where Ippo's
/// voice comes back through the computer's mic and is heard as the applicant; a phone's echo cancellation doesn't
/// need it. `flutter run --dart-define=HALF_DUPLEX=true`
const halfDuplex = bool.fromEnvironment('HALF_DUPLEX');
