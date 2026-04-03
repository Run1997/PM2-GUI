# GitHub Publish Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish the current PM2 GUI project to the new GitHub repository with a GitHub-facing README and correct ignore rules.

**Architecture:** Update repository metadata files first (`README.md`, `.gitignore`, publish docs), then verify the working tree, add the new `origin`, create the initial commit, and push `main` to GitHub. Keep packaged outputs in `dist/`, but exclude local cache directories such as `.swiftpm/`.

**Tech Stack:** Git, Swift Package Manager, Markdown

---

### Task 1: Repository Metadata

**Files:**
- Modify: `README.md`
- Modify: `.gitignore`
- Create: `docs/superpowers/specs/2026-04-03-github-publish-design.md`
- Create: `docs/superpowers/plans/2026-04-03-github-publish.md`

- [ ] **Step 1: Replace the repository README with a GitHub-facing version**
- [ ] **Step 2: Add ignore rules for `.swiftpm/`, `.DS_Store`, and local-only metadata**
- [ ] **Step 3: Write the publish design doc**
- [ ] **Step 4: Write the publish implementation plan**

### Task 2: Working Tree Hygiene

**Files:**
- Modify: `.gitignore`

- [ ] **Step 1: Remove local-only files that should not be committed**
- [ ] **Step 2: Run `git status --short` and confirm only intended files remain**

### Task 3: GitHub Publish

**Files:**
- Modify: repository git metadata

- [ ] **Step 1: Add remote `origin` for `git@github.com:Run1997/PM2-GUI.git`**
- [ ] **Step 2: Stage source, docs, scripts, packaging assets, and `dist/`**
- [ ] **Step 3: Create the initial commit**
- [ ] **Step 4: Push `main` to `origin`**

### Task 4: Verify Publish State

**Files:**
- Modify: none

- [ ] **Step 1: Run `git status --short` and confirm the tree is clean**
- [ ] **Step 2: Run `git remote -v` and confirm `origin`**
- [ ] **Step 3: Run `git log --oneline -n 1` and confirm the publish commit exists**
