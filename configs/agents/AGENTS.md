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

## Secrets & Credentials

- Never read, decrypt, or inspect secret files or credentials (e.g. `.vault_password`, `.env`, SSH/GPG/age keys, `ansible-vault view`, `sops -d`), even through a script or pipeline that avoids printing values.
- Verify secret presence indirectly through safe tool checks (such as Ansible `assert` tasks with `quiet: true` in `--check` mode) or ask the user to confirm.
