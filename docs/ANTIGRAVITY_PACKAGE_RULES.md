# Antigravity Package Rules — Read Before Coding

You are implementing the Flutter AI PDF book reader in Antigravity. The coding model may change between sessions (Gemini, OpenRouter models, etc.), so **repository documentation and the progress file are the only persistent memory**. Never rely on what a previous session "remembers".

**Reviewed:** 2026-10-17. Guides in `docs/package_guides/` are a starting point, not an oracle (see "Source of truth").

---

## 1. Session start protocol (every session, including after a model switch)

1. Read `docs/IMPLEMENTATION_PROGRESS.md` first. Identify the current phase, last verified state, known limitations, and the "next task".
2. Inspect `git status`, current branch, and last 5 commits. Do not start on a dirty tree without understanding why.
3. Inspect repository structure, `pubspec.yaml`, `pubspec.lock`, `flutter --version`, `dart --version`, and target platforms (android/ios/web/windows/macos/linux folders).
4. Run a baseline: `flutter pub get`, `flutter analyze`, `flutter test`. Record the baseline result (including pre-existing failures) before changing anything.
5. Read, in this order: `MASTER_SPEC.md`, `IMPLEMENTATION_PLAN.md`, `PACKAGE_VERSIONS.md`, `PACKAGE_IMPLEMENTATION_GUIDE.md`, `BLOC_ROUTING_STORAGE_GUIDE.md`, `OCR_ML_KIT_GUIDE.md`, `AI_PROVIDER_DIO_GUIDE.md`, `pdfrx-2.6.5-agent-guide.md`. You only need to deep-read the guides relevant to the current phase, but you must know the others exist.
6. Confirm current stable package versions and SDK compatibility against official pub.dev pages **before adding a dependency** (not for the whole list at once).
7. Update the implementation plan and progress file if they do not match the actual repository.

## 2. Source of truth (highest wins)

1. The actual repository, `pubspec.lock`, and installed package source (`~/.pub-cache/hosted/pub.dev/<pkg>-<version>/`).
2. Dart analyzer/compiler results for the resolved versions.
3. Official pub.dev API docs and changelog for the resolved version.
4. These guides.
5. General model knowledge (lowest; never use it to invent APIs).

When a guide conflicts with a higher source: follow the higher source, then **edit the guide** and add a line `> Corrected YYYY-MM-DD: <what> (verified against <source>)`.

## 3. Non-negotiable rules

- **Dependencies:** add only what the current phase needs. Never paste the whole package list. Never add `dependency_overrides` to silence a conflict; stop and report instead.
- **pdfrx:** follow `docs/package_guides/pdfrx-2.6.5-agent-guide.md` and the installed API. Do not rebuild `PdfViewer`/`PdfViewerParams` on every BLoC emission. Do not call `pdfrxFlutterInitialize()` just to show a viewer. Page numbers in the viewer API are 1-based.
- **OCR:** native PDF text (pdfrx) is primary. ML Kit needs a raster image and runs only on its documented platforms (Android/iOS). Never invent a pdfrx render API; inspect the installed source.
- **AI:** Dio behind provider adapters. Do not hardcode one provider's paths, headers, or response shape. Treat PDF text and model output as untrusted.
- **Secrets:** API keys live in `flutter_secure_storage` only. Never in `.env`, SQLite, SharedPreferences, logs, analytics, crash reports, URLs, or source. Redact `Authorization` and custom secret headers in every log path.
- **Storage:** Drift for structured data; app-managed filesystem storage for PDF bytes; store **relative** paths and resolve at runtime (absolute iOS container paths change).
- **Errors:** map exceptions to typed failures/states; show honest retry/configure options. Never fabricate an AI response, OCR result, or success state.
- **Honesty about verification:** never write "passed" for a command you did not run. If a tool is unavailable (no emulator, no device, no network), write `NOT RUN: <reason>`.
- **Scope:** do not refactor unrelated files. Do not delete user data, files, or existing guides. Preserve the user's existing pdfrx guide.

## 4. Phase discipline

- Implement **one phase per session** and stop at the phase gate. The first instruction is always P0 only.
- A phase is done only when **all** are true:
  - [ ] Code compiles; `dart format .` clean; `flutter analyze` has no new issues.
  - [ ] Tests for new logic added and `flutter test` passes (or failures are documented as pre-existing).
  - [ ] Relevant build run (e.g. `flutter build apk --debug`) or explicitly `NOT RUN`.
  - [ ] Generated code (`build_runner`) regenerated and committed if applicable.
  - [ ] `docs/IMPLEMENTATION_PROGRESS.md` updated.
  - [ ] One focused commit (or a small series) with a clear message.
- Do not begin the next phase "because there was time left".

## 5. Stop and ask the user when

- SDK/package constraints cannot be satisfied without overrides or downgrades.
- A change needs a destructive DB migration, deleting stored files, or rotating/removing stored keys.
- A guide conflict changes the architecture (not just an API name).
- The same failing test/analyzer error persists after two reasoned fix attempts.
- A requirement needs a paid/live service or a real API key.

## 6. `docs/IMPLEMENTATION_PROGRESS.md` entry template

```markdown
## YYYY-MM-DD — Phase <id> — <model/tool name>
**Goal:** …
**Changed files:** path1, path2 …
**Dependencies added/changed:** pkg ^x.y.z (reason)
**Commands run (exact result):**
- flutter pub get → OK / FAILED (summary)
- dart format . → OK
- flutter analyze → N issues (list new ones)
- flutter test → X passed / Y failed
- flutter build … → OK / NOT RUN (reason)
**Verified behavior:** …
**Known limitations / risks:** …
**Guide corrections made:** …
**Next task:** …
```

## 7. Known pitfalls to remember (details in the guides)

1. Creating `PdfViewer` inside a `BlocBuilder` that rebuilds on every page change → reloads, jumps, blank view.
2. Registering a Cubit as a get_it singleton and closing it in `dispose()` → reopening the screen breaks.
3. Using `PdfViewer.file` with a picker `content://` URI, or with a stale absolute iOS path.
4. Emitting from a Cubit after `await` without `if (isClosed) return;`.
5. Saving reading progress from early `onPageChanged` callbacks before the viewer is ready.
6. Passing a PDF straight to ML Kit (it only accepts images).
7. Treating every HTTP 429 as "out of credits", or retrying 401/403.
8. Rendering model Markdown with network images or auto-opened links (data exfiltration vector).

## First instruction

Inspect the project and complete **P0 only**: verify SDK/package compatibility, establish the architecture and baseline, and record results in `docs/IMPLEMENTATION_PROGRESS.md`. Do not implement application features in this session.
