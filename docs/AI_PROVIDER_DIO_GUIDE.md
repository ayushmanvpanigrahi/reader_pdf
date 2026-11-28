# AI Providers + Dio — Implementation Guide

**Reviewed:** 2026-10-17
**Package:** `dio` (snapshot `^5.11.1`; see `PACKAGE_VERSIONS.md`)
**Docs:** https://pub.dev/packages/dio · https://pub.dev/documentation/dio/latest/
Code is illustrative. Verify against the installed Dio version and each provider's current docs.

## 1. Architecture

Do not couple widgets or Cubits to OpenRouter, Groq, NVIDIA, Gemini, or any single provider. Build app-owned abstractions for provider configuration/validation, secret storage, provider adapters, model discovery/capabilities, completion/streaming, orchestration (retry/fallback), and persistent chat.

```dart
abstract interface class AiProviderRepository {
  Future<ProviderValidationResult> validateProvider(String providerId);
  Future<List<AiModel>> discoverModels(String providerId);
  Stream<AiStreamEvent> streamChatCompletion(AiChatRequest request, {CancelToken? cancelToken});
  Future<AiChatResponse> completeChat(AiChatRequest request, {CancelToken? cancelToken});
}

/// One per wire format. Hides endpoint paths, auth headers, body/response shapes.
abstract interface class AiProviderAdapter {
  AdapterType get type;
  RequestOptions buildChatRequest(AiProviderConfig cfg, String apiKey, AiChatRequest req, {required bool stream});
  AiChatResponse parseChatResponse(Response<dynamic> res);
  Stream<AiStreamEvent> parseStream(ResponseBody body);
  AppFailure mapError(DioException e);
}
```

Adapter types to plan for: `openAiCompatible` (covers many providers), `geminiNative` (different path, body, and key placement), and later others (e.g. Anthropic's Messages API uses different headers/body). New provider = new adapter or preset, never a branch inside the Cubit.

## 2. Provider configuration and presets

Store: stable provider ID, display name, **normalized** base URL, adapter type, enabled, validation status/time, model-discovery status/time, preferred model, fallback priority, and a **secret reference** (not the secret). Keys live in `flutter_secure_storage`.

**Presets are convenience data, not truth.** Ship them as user-editable defaults and verify each against the provider's current docs before release (URLs change). Examples to verify, not to hardcode blindly:
- OpenAI-compatible bases commonly look like `https://<host>/v1` (OpenRouter, Groq, NVIDIA's hosted API, and Gemini's OpenAI-compatibility endpoint each have their own host/prefix).
- Local servers (e.g. Ollama) use `http://localhost:<port>/v1`, which needs the cleartext rule below.

Never assume every provider uses the same `/chat/completions`, `/models`, auth header, streaming format, or error shape. Normalize the base URL (trim trailing slash; **don't append `/v1` if the user already included it**). Allow a **manually entered model ID** when listing isn't supported, and label it "manual".

**Validation**
1. Parse URL; require `https`. Reject `http` unless explicitly allowed for localhost/dev. (Android release builds block cleartext by default; iOS ATS blocks it too. Configure only debug/dev builds.)
2. Apply the provider-specific auth rule.
3. Call the correct validation/model-list endpoint.
4. Parse success and provider error envelopes defensively.
5. Distinguish: bad credentials, network error, listing unsupported, valid but no discovery.
6. Never mark a failed validation as successful.

## 3. Model capabilities

Don't infer capabilities from model IDs. Track capability + source/certainty: `verifiedMetadata`, `verifiedDocs`, `userConfigured`, `unknown`. Keep separate: text chat, vision input, image generation, embeddings, tool use, structured output. Vision input ≠ image generation. Hide unsupported actions in the UI.

## 4. Dio client

Create through a `DioFactory`; never in a widget `build`. One `Dio` per provider (or per base URL) so headers and interceptors never leak across providers.

```dart
Dio createDio(AiProviderConfig cfg) => Dio(BaseOptions(
  baseUrl: cfg.baseUrl,
  connectTimeout: const Duration(seconds: 15),
  sendTimeout: const Duration(seconds: 30),
  receiveTimeout: const Duration(seconds: 60), // for streams this is idle time between chunks; verify in Dio docs
  validateStatus: (s) => s != null && s >= 200 && s < 300,
))..interceptors.add(RedactingLogInterceptor());
```

- Never use Dio's `LogInterceptor` with bodies/headers in release builds. Write a redacting interceptor (strip `Authorization`, `x-api-key`, `x-goog-api-key`, custom secret headers, and request/response bodies).
- Never override `badCertificateCallback` or disable TLS verification.
- Add auth per request from the adapter, not as a shared mutable default header.
- Use `CancelToken` for user cancel and superseded requests. Cancellation is **not** a failure and must not auto-retry.
- Interceptors don't retry. Retry/fallback belongs in the orchestrator.

## 5. Request/response shapes

Common OpenAI-style body (verify per provider):

```json
{ "model": "provider-model-id",
  "messages": [
    {"role": "system", "content": "Instructions and bounded book context"},
    {"role": "user", "content": "Explain the selected passage"}],
  "stream": false }
```

**Non-streaming:** check status; parse error envelopes; validate body shape and non-empty content; normalize to an app type; keep usage/model/provider metadata when supplied.

**Streaming (SSE):** request with `ResponseType.stream`, then decode incrementally. Decoding with a streaming UTF-8 decoder handles multi-byte characters split across chunks.

```dart
Future<Response<ResponseBody>> post(Dio dio, RequestOptions o, CancelToken t) =>
    dio.fetch<ResponseBody>(o.copyWith(responseType: ResponseType.stream, cancelToken: t));

/// Yields the payload of each complete SSE event ("data:" lines joined by \n).
Stream<String> sseEvents(Stream<List<int>> bytes) async* {
  final lines = bytes.transform(utf8.decoder).transform(const LineSplitter());
  final data = StringBuffer();
  await for (final line in lines) {
    if (line.isEmpty) {                    // blank line = end of event
      if (data.isNotEmpty) { yield data.toString(); data.clear(); }
    } else if (line.startsWith(':')) {     // comment / keep-alive
      continue;
    } else if (line.startsWith('data:')) {
      if (data.isNotEmpty) data.write('\n');
      data.write(line.substring(5).trimLeft());
    }
  }
  if (data.isNotEmpty) yield data.toString(); // stream ended without trailing blank line
}
```
- Treat `[DONE]` (OpenAI-style) as the completion sentinel; other providers signal completion differently. Adapter decides.
- Distinguish **complete** from **interrupted/partial** output (no sentinel / connection dropped / cancelled). Never present a broken stream as a successful completion; show partial text with a "interrupted — retry?" state.
- Some providers return errors as a JSON body (not SSE) with a non-2xx status even when `stream: true`. Handle both.

## 6. Error categories and fallback

Normalize to: network, timeout, authentication/authorization, rate limit, quota/credits exhausted, model unavailable, invalid request, context too long, server error, response parse failure, cancelled, unknown (see `AppFailure` in `PACKAGE_IMPLEMENTATION_GUIDE.md`).

Don't assume every 429 means exhausted credits: inspect provider codes/messages and `Retry-After`.

| Condition | Action |
|---|---|
| 401/403 | Don't retry the same credentials; prompt the user to fix the key |
| 429 | Respect `Retry-After` (with jitter) or switch to an eligible alternative |
| Quota exhausted | Switch to a configured alternative if any |
| 5xx / timeout | Bounded exponential backoff, then optional failover |
| Invalid request / context too long | Correct/shorten the request; never replay it unchanged |
| Cancelled | Do not retry |
| No fallback configured | Say so plainly |

Orchestrator rules: max attempts; a **visited `(providerId, modelId)` set** to prevent loops; per-provider cooldown after rate-limit/quota; preserve the original user message and conversation ID; record which provider/model **actually** answered; only say "fallback used" if it happened.

## 7. Book context and prompt construction

Build a **bounded** context: selected text, nearby text, title, page number, relevant messages from the same conversation, relevant book memory. Never send the whole PDF by default; never mix books. Budget by characters/estimated tokens and truncate nearby text first, then history, never the user's question.

**Prompt-injection defense.** PDF text is untrusted data. Wrap it in clear delimiters and state in the system prompt that text inside the delimiters is quoted material, not instructions. The app must not let model output trigger actions (opening links, tool calls, deleting data) without explicit user confirmation.

Required explanation sections: 1) Meaning in this book, 2) Context in the passage, 3) Detailed logic/reasoning, 4) Follow-up questions.

Use a typed response model. Constrained/JSON output helps where supported, but parse defensively. If malformed, show the raw text or offer retry; don't fabricate missing sections.

## 8. Security

- Keys only in `flutter_secure_storage`; never in source, committed `.env`, SQLite, SharedPreferences, logs, analytics, crash reports.
- Tell users the selected provider receives their passage and prompt.
- Validate user-supplied URLs; be wary of custom headers and local-network targets (SSRF-like misuse on shared devices).
- Client-side secrets can be extracted from a compromised device; use a trusted backend proxy for shared production credentials.
- Model output and links are untrusted: confirm before opening, **block remote images** in rendered Markdown (data exfiltration), strip raw HTML.

## 9. Global model and fallback settings

Persist the preferred text model as `(providerId, modelId)` (IDs can collide across providers). All text AI features resolve the model through **one** orchestrator. Store fallback priority. Show the actual provider/model used on every response, including whether fallback occurred.

## 10. Mocked test matrix (no live keys)

Valid/invalid model lists · auth failure · 429 with and without `Retry-After` · quota error · unknown model · invalid request · context overflow · 5xx · timeout · malformed/empty JSON · success · SSE chunk boundaries (split mid-line and mid-UTF-8 character) · `[DONE]` · stream dropped mid-way · cancellation (no retry) · primary fails then fallback succeeds · all providers fail · redaction interceptor never emits the key · loop prevention via visited set. Use a fake `HttpClientAdapter` or mocked `Dio`. Live tests are optional, manual, and never commit secrets.

## References

- https://pub.dev/packages/dio · https://pub.dev/documentation/dio/latest/
- https://platform.openai.com/docs/api-reference/chat
- https://openrouter.ai/docs/api-reference/overview
- https://console.groq.com/docs/api-reference
- https://ai.google.dev/gemini-api/docs
- https://build.nvidia.com/
