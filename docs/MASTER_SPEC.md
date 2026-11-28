# AI-Powered Flutter PDF Book Reader — Master Specification

## 1. Role and objective

Act as a senior Flutter architect and developer. Build a production-oriented, maintainable AI-powered PDF book reader. The app must preserve the original PDF reading experience while adding contextual AI explanations, configurable OpenAI-compatible providers, OCR, persistent conversations, bookmarks, and saved explanations.

This document is the long-term specification, not a request to implement every feature in one operation. Read the whole specification, plan the architecture, and implement one verified phase at a time.

## 2. Non-negotiable engineering rules

- Use the latest stable Flutter/Dart versions supported by the environment and compatible package releases.
- PDF rendering: `pdfrx`.
- State management: BLoC/Cubit.
- Navigation: `go_router`.
- Networking: Dio.
- OCR: Google ML Kit Text Recognition through a compatible Flutter package.
- Use a maintainable feature-first architecture with presentation, domain, and data responsibilities.
- Use dependency injection where it improves testability.
- Persist app data locally; use secure platform-backed storage for API keys.
- Do not hardcode credentials, endpoint URLs, or model IDs.
- Do not invent package APIs; verify package docs and installed versions before implementation.
- Do not fabricate successful AI responses or silently replace failures with fake content.
- Do not claim a feature, build, or test is complete unless it has actually been implemented and verified.
- Preserve existing working code and inspect Git status before modifying a repository.

## 3. Proposed project structure

Adapt this structure to the existing repository rather than forcing unnecessary rewrites.

```text
lib/
  app/
    app.dart
    router/
    theme/
    di/
  core/
    database/
    errors/
    network/
    security/
    utils/
    widgets/
  features/
    library/
    pdf_reader/
    text_selection/
    ocr/
    ai_providers/
    ai_assistant/
    chat_history/
    bookmarks/
    highlights/
    settings/
```

Keep UI state orchestration in BLoC/Cubit. Put persistence behind repositories and provider-specific behavior behind services/adapters.

## 4. PDF library and reader — P1

Users must be able to:
- Import PDFs using a platform file picker.
- View imported documents in a library.
- Open, reopen, and remove documents.
- Display the original PDF with `pdfrx`; do not reconstruct the PDF as plain text.
- Scroll vertically smoothly, navigate pages, zoom where supported, and see page position.
- Persist and restore reading progress.
- Handle missing, inaccessible, corrupt, and unsupported files gracefully.
- Correctly manage file access, document lifecycle, and disposal.

Acceptance: import a PDF, read it, close/restart the app, and resume at the last saved page.

## 5. Text extraction and OCR — P2

Build a reliable selected-text pipeline using the capabilities of `pdfrx` and its underlying engine where supported.

Capture selected text, book/document ID, page number, and nearby context. Support words, sentences, and paragraphs to the extent supported by the PDF engine. Do not assume every PDF has a usable text layer.

Use ML Kit OCR as a fallback when text is absent or clearly incomplete, or when the user requests OCR:
1. Render only the relevant page/region at a suitable resolution.
2. Run OCR and preserve line/order information where available.
3. Match the user's selection to recognized text when possible.
4. If matching is uncertain, show an editable text preview.
5. Cache OCR results where appropriate and invalidate them if the document changes.
6. Avoid OCRing every page unnecessarily.

Do not claim precise selection/highlight geometry when the PDF or OCR pipeline cannot provide it.

Acceptance: explain a passage from both text-based and scanned PDFs, with correction available when OCR matching is uncertain.

## 6. AI provider architecture — P3

Create a provider-independent AI integration layer using Dio. Support configurable endpoints implementing the OpenAI-compatible API contract. Potential providers include OpenRouter, Groq, compatible NVIDIA endpoints, and other compatible services.

Do not assume every provider is fully compatible just because it advertises an OpenAI-style API. Google Gemini and other providers may require an adapter or a specifically compatible endpoint/authentication configuration.

Provider settings should include:
- Display name
- Base URL
- API key
- Compatibility/adapter type
- Optional custom headers only when necessary
- Enabled/disabled status
- Validation status
- Discovered models
- Preferred model and fallback priority

Allow add, edit, validate, disable, and remove actions. Validate URL syntax, test connectivity/authentication when possible, and retrieve models through the provider's supported endpoint. Report endpoint, auth, network, and model-discovery errors distinctly. A failed model listing must not be misrepresented as a successful validation.

Secure API keys with platform-backed secure storage. Never log keys or authorization headers. Explain that keys are sent to the configured provider. For a public production app, document the tradeoffs of client-side keys and the option of a trusted backend proxy.

### Model discovery and capabilities

Discover model IDs dynamically where supported. Show known metadata such as model ID, display name, provider, capability, context limits, and validation status when available.

Possible categories: text/chat, vision/image understanding, image generation, embeddings, and other supported capabilities. Only show categories the integration can actually support. Do not infer capabilities from model names alone; distinguish verified capabilities from unknown/user-configured ones.

Initially prioritize text/chat models. Store one global preferred text model and resolve it through a centralized model resolver for all text-based AI features.

## 7. AI request engine — P4

Build a reusable request engine; do not place HTTP calls in widgets or BLoCs.

Responsibilities:
- Request construction and provider adapter selection
- Authentication and redacted logging
- Timeouts and cancellation
- Streaming when supported and non-streaming fallback
- Response parsing and validation
- Error classification
- Bounded retry policy
- Rate-limit handling
- Provider/model fallback
- Usage metadata when available

Use explicit request states such as idle, preparing, connecting, streaming, completed, failed, and cancelled. Prevent duplicate submissions and stale responses overwriting newer results.

Handle at least:
- No internet, DNS, connection failures, and timeouts
- Invalid credentials and forbidden requests
- Rate limits and exhausted quota/credits
- Unsupported endpoints or models
- Invalid requests and context-length errors
- Malformed or empty responses
- Provider server errors
- Cancelled requests
- All providers unavailable

Preserve user questions and conversation state on failure. Show actionable errors and retry controls. Never fabricate an answer or suppress a real failure to pretend success.

## 8. Automatic fallback — P5

Try the user's preferred model first. Classify the failure, then retry or switch only when appropriate. Use a bounded number of attempts, avoid loops, and respect provider `Retry-After` when present.

- 429/rate limit: respect retry guidance or switch to an eligible model.
- Quota/credit exhaustion: switch provider/model if a valid alternative exists.
- 401/403: do not repeatedly retry the same invalid credentials.
- Model unavailable: try another compatible model.
- Transient server failure: bounded backoff, then switch if appropriate.
- Network failure: bounded retry; consider another provider if failure appears provider-specific.
- Invalid request: do not retry the same malformed request repeatedly.
- Context limit: trim irrelevant context or request a shorter prompt.

Allow fallback enable/disable, ordered fallback models, provider priority, and visibility of the model actually used. Do not assume a second model on the same account solves exhausted account credits.

Acceptance: when a configured model is rate-limited/unavailable, another eligible model can complete the original request without losing context.

## 9. AI explanation bottom sheet — P6

When a user selects or long-presses text, open a responsive bottom sheet without disrupting PDF reading. Show selected text, book title, and page. Let users edit uncertain text, ask follow-up questions, cancel requests, and save responses.

Initial AI response must have four sections in this order:

1. **Meaning** — explain the selected word/passage as used in this book, not just a generic dictionary definition.
2. **Context** — explain what the author communicates in the surrounding passage and how it relates to the topic.
3. **Detailed Logic and Reasoning** — explain the argument, assumptions, examples, cause/effect, and connections where supported by the text. Distinguish evidence from interpretation; do not invent author intent.
4. **Follow-up Questions** — suggest a few useful questions and allow user-written follow-ups.

Use a typed internal response model, ideally validated structured JSON when supported. Providers may return malformed or non-JSON output, so parsing must be defensive. If recovery fails, display a clearly labeled fallback explanation or an actionable error rather than crashing.

Ground answers using selected text, nearby passage, page number, available book metadata, and relevant conversation history. Do not send an entire book by default. Keep context bounded and relevant.

## 10. Conversation history and memory — P7

Persist every conversation and message locally. Suggested data includes conversation ID, book ID, selected passage, page, messages, timestamps, model/provider IDs, response status, and contextual metadata.

Required behavior:
- Save messages as they are created.
- Restore conversations after app restart.
- Continue a previous conversation or start a new one.
- Browse conversations by book.
- Delete conversations with confirmation.
- Preserve user messages when requests fail.
- Avoid duplicate or out-of-order messages.

Implement two distinct memory layers:
- Conversation memory: relevant prior messages for follow-up questions.
- Book-level memory: a compact persistent summary of concepts/questions discussed for a specific book.

Retrieve only relevant history/summary to build requests. Respect model context limits and avoid mixing different books. Let users inspect/delete saved conversations and associated memory. Never claim the AI remembers something unless it is persisted and supplied in the request context.

Only send relevant user content to the selected provider.

## 11. Bookmarks — P8

Provide a dedicated bookmarks section. Users can bookmark the current page, add/remove bookmarks, view them grouped by book, optionally add a title/note, and navigate directly to the page. Persist data across restarts. Validate page references if the source PDF changes. Keep page bookmarks distinct from text highlights and saved AI explanations.

## 12. Highlights and saved explanations — P8

Every AI response should have a save-to-highlights action. Persist the selected passage, structured explanation, book ID/title, page, conversation ID, timestamps, and useful model metadata. Repeated taps must not create duplicates. Show saved/unsaved state.

The Highlights section must support grouping by book, searching, opening the related conversation, navigating to the source page, viewing selected text alongside the explanation, and deleting saved items.

Where supported, implement persistent visual highlights on PDF text. Treat visual PDF highlights and saved AI explanations as distinct but linkable records. For scanned PDFs, region highlights are a later enhancement and should only be offered when OCR provides usable geometry.

## 13. UI and navigation — P9

Provide clear access to:
- Library
- Bookmarks
- Highlights
- AI conversation history
- Settings

Reader screen: original PDF, page navigation, progress, bookmark action, text selection/AI action, and reader settings.

AI sheet: selected text, four explanation sections, follow-up questions, input/send/cancel controls, loading/streaming status, save action, and useful model attribution.

Settings: provider management, API keys, model discovery/selection, fallback, OCR preferences, reading preferences, privacy, and data management.

Support light/dark themes, accessibility, scalable text, safe areas, keyboard-aware layouts, and responsive sizing. Avoid unnecessary animation and rebuilds.

## 14. Data persistence

Choose a suitable local database after evaluating requirements and package compatibility. Consider Drift/SQLite or another well-supported option. Use secure storage separately for credentials.

Design persistent models and relationships for:
- Book
- ReadingProgress
- Bookmark
- TextHighlight
- SavedExplanation
- Conversation
- ChatMessage
- AIProviderConfig
- AIModel
- BookMemory
- OCRPageCache (if needed)

Define keys, indexes, foreign keys, migrations, deletion behavior, and transactions. Store large PDF files in filesystem storage rather than ordinary database records unless justified. Document what happens to related records when a book is deleted.

## 15. Performance and resource management

Test small, large, scanned, mixed-content, multi-column, and unusual-page-size PDFs. Avoid repeated parsing, unnecessary OCR, oversized AI context, duplicate requests, and needless rebuilds. Dispose of document/image/network/stream resources. Cancel obsolete requests. Preserve reading accuracy.

## 16. Testing

Unit-test provider validation, model normalization, request construction, response parsing, fallback, retry policy, error classification, context construction, OCR quality decisions, and persistence.

Widget-test the library, reader states, AI sheet, loading/error states, follow-up questions, highlights, bookmarks, and settings.

Integration-test:
1. Import/reopen a PDF.
2. Resume a saved page.
3. Select text and request an explanation.
4. Continue a conversation.
5. Restore conversation after restart.
6. Save and reopen a highlight and navigate to its page.
7. Trigger fallback with mocked providers.
8. OCR a scanned PDF.
9. Handle all providers unavailable without crashing.

Use deterministic mocked HTTP responses. Live API tests must be optional and must not require secrets in source control.

Run, when supported:
- `flutter pub get`
- `dart format .`
- `flutter analyze`
- `flutter test`
- Relevant platform builds/integration tests

Never report a command as successful unless it was executed and its output verified.

## 17. Implementation order

- **P0 — Foundation:** inspect repository/Git status, architecture, dependency compatibility, routing, BLoC/Cubit, Dio, DI, error handling, storage.
- **P1 — PDF reader:** import, render, scroll, page navigation, progress.
- **P2 — Text extraction/OCR:** selection, nearby context, OCR fallback, correction.
- **P3 — AI providers:** endpoint configuration, secure keys, validation, model discovery, global model.
- **P4 — AI engine:** request/response, streaming, cancellation, typed errors.
- **P5 — Fallback:** classification, bounded retries, provider/model failover.
- **P6 — Explanation sheet:** four sections, grounding, follow-ups.
- **P7 — Chat and memory:** persistence, restore, book-level summaries.
- **P8 — Bookmarks/highlights:** persistence and navigation.
- **P9 — UI/performance refinement:** accessibility, themes, resource handling.
- **P10 — Final verification:** tests, builds, bug fixes, setup docs, limitations.

A documented dependency may justify adjusting this order, but record the reason.

## 18. Coding-agent working method

At the beginning:
1. Inspect repository files, dependencies, Git status, and platform targets.
2. Identify compatibility constraints and risks.
3. Create/update `docs/IMPLEMENTATION_PLAN.md`.
4. Create/update `docs/IMPLEMENTATION_PROGRESS.md`.
5. Begin with P0 only.

For each phase:
1. State the objective and files/components affected.
2. Implement and integrate the feature.
3. Add relevant tests.
4. Run formatting, analysis, and applicable tests.
5. Fix discovered issues before marking the phase complete.
6. Record changed files, actual command results, limitations, and next task.

Do not generate disconnected placeholder code for future phases. If context is limited, finish at a stable checkpoint and update the progress file so another model/session can continue from the repository state. Ask questions only when ambiguity would materially change the implementation; otherwise document a sensible default.

## 19. Definition of done

The project is not complete just because screens render. Verify:
- PDF reading and progress work.
- Text extraction and OCR are reliable enough for supported PDFs.
- Multiple providers can be configured and models discovered.
- Global text model selection is respected.
- Explanations follow the four sections and support follow-ups.
- Errors and fallback are bounded and honest.
- Conversations and book memory persist correctly.
- Bookmarks and saved explanations navigate to the correct page.
- Credentials are secured and redacted from logs.
- Tests and static analysis are run and results recorded.
- Supported target builds succeed.
- Setup instructions and limitations are documented.

## 20. First instruction

Start with P0 only. Inspect the project and establish the foundation. Do not implement PDF or AI features until the foundation is reviewed and verified. Report actual changes, command outputs, test results, known limitations, and the exact next task.
