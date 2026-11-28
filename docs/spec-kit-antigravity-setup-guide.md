# Spec Kit (`github/spec-kit`) Setup & Usage Guide for Antigravity

> **Purpose:** This document provides complete setup instructions, workflow commands, and operating rules for using **GitHub Spec Kit** (`specify-cli`) with **Antigravity** (`agy` integration) inside the target Flutter project (`D:\app_development\book_reader_app\pdf_reader`). Give this file to your AI coding assistant so it knows how Spec Kit is structured, initialized, and executed in this workspace.

---

## 1. Overview

**Spec Kit** (`https://github.com/github/spec-kit`) is an open-source toolkit that gives AI coding agents structured workflows, reusable Markdown templates, and documented outcomes across three independent entry points:

1. **Spec-Driven Development (SDD)** *(Core)* — Define *what* to build and *why*, plan *how* to build it, break it into tasks, implement, and verify convergence.
2. **Bug Fixing** *(Extension: `bug`)* — Assess root cause, apply a scoped fix, and verify resolution.
3. **Idea Assessment** *(Extension: `assess`)* — Evaluate feasibility and produce a documented `go`, `needs-clarification`, or `kill` decision before writing code.

### Prerequisites
- **Python:** 3.11+
- **Package/Tool Manager:** `uv`
- **Coding Agent:** Antigravity IDE (`v2.0.0+`) or Antigravity CLI (`v1.0.0+`)

---

## 2. Installation & Project Initialization

Run the following commands in PowerShell or Command Prompt on Windows:

### Step 1: Install the Specify CLI
```powershell
uv tool install specify-cli
```
*(To upgrade an existing installation later, run `uv tool upgrade specify-cli`.)*

### Step 2: Initialize Spec Kit in the Existing Project
Navigate to the project root and initialize with the Antigravity integration key (`agy`):

```powershell
cd D:\app_development\book_reader_app\pdf_reader
specify init --here --integration agy
```

### What `specify init` Creates
Running `specify init --here --integration agy` adds Spec Kit scaffolding **without overwriting existing source code**:
- `.specify/` — Stores project memory (`constitution.md`), feature specifications, implementation plans, task lists, bug reports, and assessment artifacts.
- `.agents/skills/` — Installs Antigravity-compatible agent skills that expose `/speckit-*` slash commands in the Antigravity agent chat.

*(Note: If `.specify/` already exists and you only need to install or repair the Antigravity skill bindings, run `specify integration install agy`.)*

---

## 3. Core Workflow: Spec-Driven Development (SDD)

Run `/speckit-*` commands **inside Antigravity's agent chat** (not the terminal), **one at a time**, reviewing the generated Markdown files in `.specify/` before proceeding to the next step.

### Step 1: Establish the Project Constitution (Run Once per Project)
Define architectural rules, tech stack constraints, and quality standards in `.specify/memory/constitution.md`:

```text
/speckit-constitution Follow feature-first clean architecture. Use Flutter with Riverpod, flutter_hooks, and go_router (StatefulShellRoute), keeping the warm Neomorphic UI design system and existing document rendering (pdfrx / flutter_epub_viewer) intact. Do not break existing features or introduce unapproved state management libraries.
```

### Step 2: Specify What to Build (`/speckit-specify`)
Describe the feature requirements, user behavior, and acceptance criteria (**focus on WHAT and WHY — omit implementation/tech details here**):

```text
/speckit-specify <Describe the feature, user flow, and expected outcomes>
```

### Step 3: Create the Technical Plan (`/speckit-plan`)
Define **HOW** to build the specified feature (state management providers, data models, repositories, UI components, API endpoints):

```text
/speckit-plan <Specify technical architecture, Riverpod providers, models, and UI integration details>
```

### Step 4: Generate Atomic Tasks (`/speckit-tasks`)
Break the approved plan down into small, ordered, executable tasks:

```text
/speckit-tasks
```

### Step 5: Implement the Tasks (`/speckit-implement`)
Instruct Antigravity to execute the generated task list and write/update project files:

```text
/speckit-implement
```

### Step 6: Verify Convergence (`/speckit-converge`)
Verify that the implemented code matches the specification and resolve any remaining gaps. Repeat `/speckit-implement` and `/speckit-converge` until convergence reports `Converged`:

```text
/speckit-converge
```

---

## 4. Optional Extensions (Bug Fixing & Idea Assessment)

Extensions are installed via the terminal in the project root (`D:\app_development\book_reader_app\pdf_reader`) and invoked via slash commands in Antigravity chat.

### A. Bug-Fixing Workflow (`bug` extension)
Use when diagnosing and fixing broken behavior without running a full feature spec:

1. **Install in terminal:**
   ```powershell
   specify extension add bug
   ```
2. **Run in Antigravity chat (one at a time):**
   ```text
   /speckit-bug-assess "<Describe the bug symptom>" slug=<short-bug-slug>
   /speckit-bug-fix slug=<short-bug-slug>
   /speckit-bug-test slug=<short-bug-slug>
   ```
3. **Review output:** Reports are saved in `.specify/bugs/<short-bug-slug>/`. Check that the final verdict is `verified` (rather than `partial` or `failed`).

### B. Idea Assessment Workflow (`assess` extension)
Use to evaluate whether a complex feature idea is worth building before writing specs or code:

1. **Install in terminal:**
   ```powershell
   specify extension add assess
   ```
2. **Run in Antigravity chat (one at a time):**
   ```text
   /speckit-assess-intake "<Describe the idea>" slug=<short-idea-slug>
   /speckit-assess-research slug=<short-idea-slug>
   /speckit-assess-define slug=<short-idea-slug>
   /speckit-assess-shape slug=<short-idea-slug>
   /speckit-assess-decide slug=<short-idea-slug>
   ```
3. **Review output:** Artifacts are saved in `.specify/assessments/<short-idea-slug>/` with a final decision (`go`, `needs-clarification`, or `kill`). If `go`, pass the handoff summary from `decision.md` into `/speckit-specify`.

---

## 5. Useful CLI Management Commands

Run these from `D:\app_development\book_reader_app\pdf_reader`:

| Command | Purpose |
| :--- | :--- |
| `specify init --here --integration agy` | Initialize Spec Kit for Antigravity in the current directory |
| `specify integration install agy` | Reinstall or update Antigravity `.agents/skills/` bindings |
| `specify extension search` | Search available community/bundled extensions |
| `specify extension add <name>` | Install an extension (e.g., `bug`, `assess`) |
| `specify preset search` | Search workflow/template presets |
| `specify workflow search` | Search automated workflows |
| `specify bundle search` | Search curated role/team bundles |

---

## 6. Rules for the AI Assistant Working in This Repo

1. **Respect the Constitution:** Always read and obey `.specify/memory/constitution.md` before proposing plans or editing code.
2. **Separation of Concerns Across Stages:**
   - Keep `/speckit-specify` strictly focused on user requirements and acceptance criteria (no framework/library choices).
   - Keep `/speckit-plan` focused on technical architecture, file paths, state management, and data contracts.
3. **Stage-by-Stage Execution:** Never skip straight to coding when executing an SDD workflow; generate and verify the spec, plan, and tasks artifacts in `.specify/` first.
4. **Preserve Existing Codebase:** When working in `D:\app_development\book_reader_app\pdf_reader`, integrate cleanly into existing feature modules without breaking existing functionality.
