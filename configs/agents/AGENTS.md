# Global Agent Guidelines

Default workflow and conventions across repositories. Repository-local `AGENTS.md` files take precedence where they specify project-specific rules.

## Git & Parallel Sessions

- Keep the main checkout clean on `main` (or the repo's default branch). Do feature work in a sibling git worktree under `<repo>-worktrees/<slug>` (e.g. `flow start <branch>` or `flow add <branch>`) so parallel sessions do not collide.
- Clean up merged worktrees and branches after PR merge (`flow done -D` for squash-merged PRs, or `flow done`).
- Never commit directly to `main`. Branch, push, and open a PR.

## Commits & Pull Requests

- Write custom conventional commit messages (`feat(scope):`, `fix(scope):`, `chore:`, `ci:`, `docs:`, `refactor(scope):`) with a concise body explaining what changed and why.
- Write custom PR titles and descriptions (`gh pr create --title ... --body ...`) rather than using `--fill`.

## Communication & Command Handover

- Keep responses concise and direct. Ask clarifying questions rather than guessing when intent or design preferences are unclear.
- When handing over multiple dependent shell commands for the user to run, chain them with `&&` in a single code block.
