# Implementation Plan

## Purpose

Use this plan with `MASTER_SPEC.md`. Implement one phase at a time, verify it, and update `IMPLEMENTATION_PROGRESS.md` before moving on.

## Phase overview

| Phase | Priority | Scope | Exit criteria |
|---|---|---|---|
| P0 | Critical | Repository inspection, architecture, dependencies, routing, BLoC/Cubit, Dio, DI, storage foundation | App builds; architecture documented; analysis/tests run |
| P1 | Critical | PDF import, library, `pdfrx` rendering, scrolling, page navigation, reading progress | Import/open/read/restart/resume workflow works |
| P2 | Critical | Text selection, extraction, surrounding context, ML Kit OCR fallback | Text and scanned PDF passage extraction tested |
| P3 | Critical | Provider configuration, secure keys, validation, model discovery, global text model | At least one compatible provider configured and tested with mocks |
| P4 | Critical | AI request lifecycle, response parsing, streaming where supported, cancellation, errors | Success and failure paths tested deterministically |
| P5 | High | Rate-limit/quota classification, bounded retry, model/provider fallback | Mocked failover succeeds without duplicate/lost request |
| P6 | Critical | Explanation bottom sheet, four sections, book context, follow-ups | End-to-end mocked explanation flow works |
| P7 | High | Persistent conversations, restore, conversation/book memory | Restart restores correct book-scoped conversation/context |
| P8 | High | Page bookmarks, saved AI explanations, Highlights view, navigation | Saved items persist and return to correct page |
| P9 | Medium | UI polish, accessibility, themes, performance, resource lifecycle | Large-document and extended-session checks completed |
| P10 | Critical | Integration tests, analysis, builds, bug fixes, docs | Results and known limitations documented |

## Required practice for every phase

1. Read the master specification and current progress file.
2. Inspect relevant files before editing.
3. Identify scope and dependencies.
4. Implement only this phase and necessary prerequisites.
5. Add or update tests.
6. Run `dart format .`, `flutter analyze`, `flutter test`, and applicable build checks.
7. Fix errors that the environment allows you to fix.
8. Record actual outcomes; do not mark unrun checks as passed.
9. Update `IMPLEMENTATION_PROGRESS.md`.
10. Stop at a stable checkpoint and state the next phase.

## Technical risks to resolve early

- `pdfrx` selection/text extraction behavior and mapping text to page coordinates.
- Rendering selected pages/regions for OCR without excessive memory use.
- OpenAI-compatible endpoint differences, authentication, model listing, and response shapes.
- Provider/model capability metadata may be missing or inaccurate.
- Rate limits and quota failures differ by provider.
- Secure API key storage differs by target platform.
- PDF file access and persistence differ across Android, iOS, desktop, and web.
- Streaming cancellation and stale-response handling.
- Book-level memory must not mix unrelated books.
- Visual highlights may not be possible for every scanned or unusual PDF.

Resolve these risks by checking current official package/provider documentation and validating behavior in small prototypes where necessary. Record decisions and limitations.

## Status and next steps

- **P0 — Foundation:** Completed and verified (analysis clean, 16 tests passing, web build passing, Android debug APK passing).
- **P1 — PDF Library and Reader:** Completed and verified (analysis clean, 28 tests passing, Android debug APK passing, real device verified).
- **P2 — Text Extraction and OCR:** Completed and verified (analysis clean, 44 tests passing, OCR fallback, editable text sheet, surrounding context extraction).
- **UI_00 & UI_01 — Folio Design System, Library Grid, Cover Pipeline & Stabilization (2026-11-28 to 2026-11-29):** Implemented `lib/core/design_system/*`, bundled Mulish/Instrument Sans fonts, `PdfrxCoverThumbnailService` + LIFO `ThumbnailQueue`, `LibraryGrid` + `BookCoverCard`, fixed 170 analyzer issues (`error/flutter_analyze_report.md`), and fixed 4 library/UI bugs (duplicate PDF warning + rename uniqueness check, `_LoadingCover` `MediaQuery` fix, compact 22 dp ⋮ scrim + black/blue progress badge, and `_RenameBookDialog` controller disposal on Cancel). `dart analyze lib` passes with 0 issues; see `docs/IMPLEMENTATION_PROGRESS.md` for open test-file errors and the Windows `pdfium_dart` host test blocker.
- **Next phases:**
  - Reconcile the 2 open test-file issues (`color_scheme_test.dart` import and `book_cover_card_test.dart` loading expectation) and finish remaining **UI_02** features (selection mode, batch delete dialog, `/book/:bookId` detail screen) if requested.
  - **P3 — Provider configuration** (secure keys, validation, model discovery, global text model). Do not begin until requested.
