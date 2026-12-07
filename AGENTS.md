# nix-config

nix-darwin + home-manager flake. Profile name is read from `~/.config/nix-darwin-profile` (default `base`).

## Workflow

- Keep `~/.config/nix-config` clean on `main`. Do feature work in a sibling git worktree under `~/.config/nix-config-worktrees/<slug>` (e.g. `flow start feat/foo`, `flow add feat/foo`, or `git worktree add -b feat/foo ~/.config/nix-config-worktrees/feat-foo main`) so parallel sessions don't collide.
- Remove merged worktrees (`flow done -D` after squash merges, or `flow done` / `git worktree remove ...`) after PR merge.
- Rebuild/activate with `scripts/nrs` (not `darwin-rebuild switch`; see the comment in the script for why). `nrs`, `nfmt`, and `nlint` automatically target the current worktree when run inside one, falling back to `~/.config/nix-config`.
- Never commit to `main`. Branch, push, open a PR; CI gates on the `ci-ok` job.
- Write custom conventional commit messages (`fix(scope):`, `chore:`, `feat(scope):`, `ci:`, `docs:`) with a concise body explaining what changed and why.
- Write custom PR titles and descriptions (`gh pr create --title ... --body ...`) rather than using `--fill`.

## Sandbox limits

- Agents can't reach the Nix daemon socket, so `nix build`/`nrs` must be run by the user.
- `git push` and `gh` may be blocked; if so, hand the user the commands.
- When handing over multiple dependent commands, chain them with `&&` in a single code block.
