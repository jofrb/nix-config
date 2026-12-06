---
name: repo-next
description: >-
  Summarizes what to work on next in the current repository by cross-referencing
  TODO/backlog files (and GitHub issues/PRs when available) against recent git
  commits, active branches, and worktrees. Use when the user asks "what's next",
  asks for a TODO summary, or wants to choose the next task in a repo.
---

# Repo Next — TODO & Backlog Triage

Give the user a concise, accurate overview of what they could work on next in the
current repository without recommending work that is already completed or in flight.

## Steps

1. **Gather backlog sources** at the repository root:
   - Read `TODO.md` (and any `ROADMAP.md`, `TASKS.md`, or `NEXT.md` if present).
   - If `gh` is available and authenticated, check open PRs (`gh pr list --limit 15`)
     and open issues (`gh issue list --limit 15`) as best-effort context.
2. **Cross-reference against repo state**:
   - Inspect recent commits (`git log -n 30 --oneline`) on `main` / `HEAD`.
   - Inspect active worktrees (`git worktree list`) and local branches (`git branch`).
   - When a TODO item looks suspiciously close to a recent commit or existing file,
     verify directly in the codebase before claiming it is done or still pending.
3. **Present a scannable summary** with these sections (omit empty ones):
   - **Already done (stale in TODO):** unchecked items whose work is already merged,
     citing the commit or file. Offer to check them off.
   - **In progress:** items tied to open PRs, active branches, or existing worktrees.
   - **Quick wins:** small, self-contained tasks ready to pick up right now.
   - **Larger tracks:** multi-step initiatives or epics, noting the concrete first step.
   - **Suggested next command:** for each top candidate, include a ready-to-run
     `flow start <branch>` suggestion (using conventional branch prefixes like
     `feat/`, `fix/`, `chore/`, `ci/`, `docs/`).

## Guidelines

- Stay concise: group related items instead of dumping every bullet verbatim.
- Never modify files unless the user explicitly asks you to check off stale items
  or start a task.
