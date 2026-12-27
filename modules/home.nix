{
  pkgs,
  lib,
  config,
  ...
}:

let
  githubPubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK+XphwAOB6mINzUM2AX7Zir9dxNAmFz5bW42vyyiIlw";
in
{
  imports = [
    ./home/zen.nix
  ];

  home.stateVersion = "25.05";
  home.username = "froeb";
  home.homeDirectory = "/Users/froeb";

  # ── PATH additions ────────────────────────────────────────────────────────────
  home.sessionPath = [
    "$HOME/.local/bin"
  ];

  # ── Environment variables ─────────────────────────────────────────────────────
  home.sessionVariables = {
    DOCKER_DEFAULT_PLATFORM = "linux/amd64";
    EDITOR = "vim";
    LANG = "en_US.UTF-8";
    VISUAL = "vim";
  };

  # ── CLI packages ─────────────────────────────────────────────────────────────
  home.packages = with pkgs; [
    bat # better cat
    eza # better ls
    fd # better find
    fzf # fuzzy finder
    gh # GitHub CLI
    bottom # process viewer (binary: btm)
    wget
    jq # JSON processor
    ripgrep # better grep
    statix # nix linters
    deadnix # nix linters
    nix-output-monitor # better nix build output (nom)
    pkgs.nerd-fonts.jetbrains-mono
    (pkgs.writeShellScriptBin "docker" ''exec ${pkgs.podman}/bin/podman "$@"'')
    (pkgs.writeShellScriptBin "sudo" (builtins.readFile ../scripts/sudo))
  ];

  # ── zsh ──────────────────────────────────────────────────────────────────────
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    dotDir = "${config.xdg.configHome}/zsh";

    history = {
      size = 50000;
      save = 50000;
      ignoreAllDups = true;
      share = true;
    };

    shellAliases = {
      t = "tmux";
      tn = "tmux new -s";
      tls = "tmux list-sessions";
      tk = "tmux kill-session -t";
      cat = "bat";
      ls = "eza --icons";
      ll = "eza -lah --icons";
      find = "fd";
      gst = "git status";
      gcmsg = "git commit -m";
      ga = "git add ";
      gaa = "git add .";
      gco = "git checkout";
      gcm = "git checkout main";
      gcb = "git checkout -b";
      gp = "git push";
      gpf = "git push --force-with-lease";
      gl = "git pull";
      gd = "git diff";
      glog = "git log --oneline --graph --decorate --all";
      grb = "git rebase";
      grbi = "git rebase -i";
      grba = "git rebase --abort";
      grbc = "git rebase --continue";
      "gcn!" = "git commit --amend --no-edit";
    };

    initContent = ''
      # Homebrew
      eval "$(/opt/homebrew/bin/brew shellenv)"

      # Bitwarden SSH agent — fixed socket path (no slow lsof scan).
      # Requires: Bitwarden Desktop → Settings → SSH Agent → enabled
      if [[ -S "$HOME/.bitwarden-ssh-agent.sock" ]]; then
        export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
      fi

      # `nix develop` normally drops into a bare bash shell with bash's own
      # prompt. Force it into zsh instead, pinned to our own starship config,
      # so the customized prompt (incl. the $nix_shell segment) is always used.
      nix() {
        if [[ "$1" == "develop" ]]; then
          STARSHIP_CONFIG="$HOME/.config/starship.toml" command nix "$@" --command zsh
        else
          command nix "$@"
        fi
      }

      # Resolve the active nix-config worktree if inside one, else ~/.config/nix-config.
      _nix_config_dir() {
        local default_dir="$HOME/.config/nix-config"
        local common_dir
        if common_dir=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) \
          && [[ "$common_dir" == "$default_dir/.git" ]]; then
          git rev-parse --show-toplevel
        else
          print -r -- "$default_dir"
        fi
      }

      nfmt() {
        (cd "$(_nix_config_dir)" && nix fmt "$@")
      }

      nlint() {
        local dir
        dir=$(_nix_config_dir)
        statix check "$dir" && deadnix "$dir"
      }

      # Attach/switch to a named tmux session (creating it if needed), or
      # attach to the most recent session (creating "main" if no server exists).
      ta() {
        if [[ $# -gt 0 ]]; then
          if [[ -n "$TMUX" ]]; then
            tmux has-session -t "=$1" 2>/dev/null || tmux new-session -d -s "$1"
            tmux switch-client -t "=$1"
          else
            tmux new-session -A -s "$1"
          fi
        else
          if [[ -n "$TMUX" ]]; then
            tmux choose-tree -Zs
          else
            tmux attach || tmux new-session -s main
          fi
        fi
      }

      # Personal dev-workflow CLI (worktrees live in a sibling `<repo>-worktrees/` dir).
      # Usage:
      #   flow next [focus...]              AI summary of what's next, cross-referenced with git history
      #   flow start [-b base] <br> [prompt] create/open worktree in cmux workspace (or tmux fallback)
      #   flow done [-D] [name]             remove worktree + branch + cmux/tmux workspace (-D if squash-merged)
      #   flow add <branch> [base]          create/open worktree and cd into it (no tmux)
      #   flow cd [name]                    cd to a worktree (or main checkout if omitted)
      #   flow ls                           list active worktrees
      #   flow prune                        prune stale worktree metadata
      flow() {
        local cmd="''${1:-ls}"
        shift 2>/dev/null || true

        case "$cmd" in
          next)
            flow-next "$@"
            return $?
            ;;
          start)
            flow-start "$@"
            return $?
            ;;
        esac

        local common_dir
        common_dir=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || {
          print -u2 "flow: not inside a git repository"
          return 1
        }
        local main_root="''${common_dir%/.git}"
        local wt_base="''${main_root}-worktrees"

        case "$cmd" in
          add)
            local branch="$1"
            if [[ -z "$branch" ]]; then
              print -u2 "Usage: flow add <branch> [base]"
              return 1
            fi
            local slug="''${branch//\//-}"
            local wt_path="$wt_base/$slug"
            mkdir -p "$wt_base"
            if git show-ref --verify --quiet "refs/heads/$branch"; then
              git worktree add "$wt_path" "$branch" && cd "$wt_path"
            else
              local base="$2"
              if [[ -z "$base" ]]; then
                if git show-ref --verify --quiet refs/heads/main; then
                  base="main"
                else
                  base="HEAD"
                fi
              fi
              git worktree add -b "$branch" "$wt_path" "$base" && cd "$wt_path"
            fi
            ;;
          cd)
            local name="$1"
            if [[ -z "$name" || "$name" == "main" ]]; then
              cd "$main_root"
            else
              cd "$wt_base/''${name//\//-}"
            fi
            ;;
          done)
            local del_flag="-d"
            if [[ "$1" == "-D" ]]; then
              del_flag="-D"
              shift
            fi
            local name="$1"
            local wt_path branch toplevel
            if [[ -z "$name" ]]; then
              toplevel=$(git rev-parse --show-toplevel)
              if [[ "$toplevel" == "$main_root" ]]; then
                print -u2 "flow done: refusing to remove main worktree (pass a worktree name)"
                return 1
              fi
              wt_path="$toplevel"
            else
              wt_path="$wt_base/''${name//\//-}"
            fi
            branch=$(git -C "$wt_path" branch --show-current 2>/dev/null || true)
            if [[ "$PWD" == "$wt_path" || "$PWD" == "$wt_path/"* ]]; then
              cd "$main_root"
            fi
            git worktree remove "$wt_path" || return $?
            local branch_kept=0
            if [[ -n "$branch" ]]; then
              if ! git -C "$main_root" branch "$del_flag" "$branch" 2>/dev/null; then
                branch_kept=1
                print -u2 "flow done: kept branch '$branch' (use 'git branch -D $branch' if squash-merged)"
              fi
            fi
            if [[ -n "$CMUX_WORKSPACE_ID" ]] && command -v cmux >/dev/null 2>&1; then
              local ws_title="''${main_root:t}: ''${wt_path:t}"
              local ws_ref
              ws_ref=$(cmux --json list-workspaces 2>/dev/null \
                | jq -r --arg title "$ws_title" '
                    (if type == "array" then . else (.workspaces // []) end)
                    | map(select((.title // .name // "") == $title))
                    | .[0] | (.ref // .workspace_ref // .id // .workspace_id // empty)
                  ' 2>/dev/null || true)
              if [[ -n "$ws_ref" ]]; then
                if [[ "$branch_kept" -eq 1 ]]; then
                  cmux notify --title "flow done" --subtitle "$ws_title" \
                    --body "Worktree removed; kept branch '$branch' (use git branch -D $branch)" >/dev/null 2>&1 || true
                fi
                cmux close-workspace --workspace "$ws_ref" >/dev/null 2>&1 || true
              fi
            fi
            if command -v tmux >/dev/null 2>&1; then
              local repo_name="''${main_root:t}"
              local sess_name="''${repo_name//[.:]/-}"
              local win_name="''${wt_path:t}"
              win_name="''${win_name//[.:]/-}"
              if tmux has-session -t "=$sess_name" 2>/dev/null; then
                local win_id
                win_id=$(tmux list-windows -t "=$sess_name" -F $'#{window_id}\t#{window_name}' 2>/dev/null \
                  | awk -F '\t' -v w="$win_name" '$2 == w { print $1; exit }')
                if [[ -n "$win_id" ]]; then
                  if [[ "$branch_kept" -eq 1 && -n "$TMUX" ]]; then
                    tmux display-message -d 5000 "flow done: worktree removed; kept branch '$branch' (use git branch -D $branch)"
                  fi
                  tmux kill-window -t "$win_id" 2>/dev/null || true
                fi
              fi
            fi
            ;;
          ls)
            git worktree list
            ;;
          prune)
            git worktree prune
            ;;
          *)
            print -u2 "Usage: flow {next [focus]|start [-b base] <br> [prompt]|done [-D] [name]|add <br> [base]|cd [name]|ls|prune}"
            return 1
            ;;
        esac
      }
    '';
  };

  # ── Tmux ──────────────────────────────────────────────────────────────────────
  programs.tmux = {
    enable = true;
    mouse = true;
    baseIndex = 1;
    historyLimit = 50000;
    keyMode = "vi";
    prefix = "C-a";
    terminal = "tmux-256color";

    extraConfig = ''
      # ── Terminal & status ─────────────────────────────────────────────────────────────
      set -as terminal-features ",xterm-ghostty:RGB,xterm-256color:RGB"
      set -g renumber-windows on
      set -g status-left-length 30

      # ── Windows & splits ──────────────────────────────────────────────────────────────
      bind-key c new-window -c "#{pane_current_path}"
      bind-key -n 'M-|' split-window -h -c "#{pane_current_path}"
      bind-key -n 'M-_' split-window -v -c "#{pane_current_path}"
      unbind '"'
      unbind %

      # ── Pane navigation (no prefix needed) ──────────────────────────────────────────
      bind-key -n C-h select-pane -L
      bind-key -n C-j select-pane -D
      bind-key -n C-k select-pane -U
      bind-key -n C-l select-pane -R

      # ── Copy mode vim bindings ───────────────────────────────────────────────────────────
      bind-key -T copy-mode-vi v send-keys -X begin-selection
      bind-key -T copy-mode-vi V send-keys -X select-line
      bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel
      bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
    '';

    plugins = with pkgs.tmuxPlugins; [
      {
        plugin = resurrect;
        extraConfig = ''
          set -g @resurrect-capture-pane-contents 'on'
        '';
      }
      {
        plugin = continuum;
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '10'
        '';
      }
    ];
  };

  # ── starship prompt ───────────────────────────────────────────────────────────
  programs.starship = {
    enable = true;
    settings = {
      add_newline = true;

      # What shows on each line and in what order
      format = lib.concatStrings [
        "$username"
        "$hostname"
        "$directory"
        "$git_branch"
        "$git_status"
        "$nodejs"
        "$docker_context"
        "$nix_shell"
        "$cmd_duration"
        "$line_break"
        "$character"
      ];

      right_format = lib.concatStrings [
        "$battery"
        "$time"
      ];

      directory = {
        style = "bold blue";
        truncation_length = 3;
        truncate_to_repo = true; # shortens path inside git repos
      };

      git_branch = {
        symbol = " ";
        style = "bold purple";
        format = "[$symbol$branch]($style) ";
      };

      git_status = {
        ahead = "⇡$count";
        behind = "⇣$count";
        diverged = "⇕⇡$ahead_count⇣$behind_count";
        modified = "!$count";
        untracked = "?$count";
        staged = "+$count";
        deleted = "✘$count";
        style = "bold red";
      };

      nix_shell = {
        symbol = " ";
        style = "bold cyan";
        format = "[$symbol$state( \\($name\\))( lvl:$level)]($style) ";
        heuristic = true; # also detect `nix shell` (not just nix-shell/nix develop)
      };

      cmd_duration = {
        min_time = 2000; # only show if command took >2 seconds
        format = "[took $duration](bold yellow) ";
      };

      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };

      username = {
        show_always = false; # only show when SSH or root
        style_user = "bold green";
        style_root = "bold red";
        format = "[$user]($style) ";
      };

      hostname = {
        ssh_only = true;
        style = "bold yellow";
        format = "[@$hostname]($style) ";
      };

      nodejs = {
        symbol = " ";
        style = "bold green";
        format = "[$symbol$version]($style) ";
      };

      docker_context = {
        symbol = " ";
        style = "bold blue";
        format = "[$symbol$context]($style) ";
        only_with_files = true;
      };

      battery = {
        full_symbol = "󰁹 ";
        charging_symbol = "󰂄 ";
        discharging_symbol = "󰂃 ";
        format = "[$symbol$percentage]($style) ";
        display = [
          {
            threshold = 20;
            style = "bold red";
          }
          {
            threshold = 40;
            style = "bold yellow";
          }
          {
            threshold = 75;
            style = "bold green";
          }
        ];
      };

      time = {
        disabled = false;
        format = "[🕐 $time]($style) ";
        style = "dimmed white";
        time_format = "%H:%M";
      };
    };
  };

  # ── git ───────────────────────────────────────────────────────────────────────
  programs.git = {
    enable = true;
    signing = {
      format = "ssh";
      key = "${config.home.homeDirectory}/.ssh/github.pub";
      signByDefault = true;
      allowedSigners = ''
        johan@froeb.se namespaces="git" ${githubPubKey}
      '';
    };
    settings = {
      user.name = "Johan Fröb";
      user.email = "johan@froeb.se";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      merge.conflictstyle = "diff3";
      diff.colorMoved = "default";
      diff.algorithm = "histogram";
      init.defaultBranch = "main";
      core.editor = "vim";
    };
  };

  # ── SSH ───────────────────────────────────────────────────────────────────────
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 60;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "auto";
        ControlPath = "~/.ssh/cm-%C";
        ControlPersist = "20m";
      };
      strutserver = {
        HostName = "192.168.88.6";
        User = "u1frob";
        IdentityFile = "~/.ssh/johan@strutserver.pub";
        IdentityAgent = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
        IdentitiesOnly = "yes";
      };
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      side-by-side = true;
      line-numbers = true;
    };
  };

  # ── direnv + nix-direnv ───────────────────────────────────────────────────────
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  # ── atuin ─────────────────────────────────────────────────────────────────────
  programs.atuin = {
    enable = true;
    enableZshIntegration = true;
  };

  # ── zoxide ────────────────────────────────────────────────────────────────────
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [
      "--cmd"
      "cd"
    ];
  };

  # ── Application configs  ─────────────────────────────────────────────────────
  # ── Cheat script ──────────────────────────────────────────────────────────────
  home.file.".local/bin/cheat" = {
    source = ../scripts/cheat;
    executable = true;
  };

  # ── nrs script ────────────────────────────────────────────────────────────────
  home.file.".local/bin/nrs" = {
    source = ../scripts/nrs;
    executable = true;
  };

  # ── Dev-workflow (`flow`) scripts ─────────────────────────────────────────────
  home.file.".local/bin/flow-next" = {
    source = ../scripts/flow-next;
    executable = true;
  };

  home.file.".local/bin/flow-start" = {
    source = ../scripts/flow-start;
    executable = true;
  };

  home.file.".local/bin/agy-cmux-hook" = {
    source = ../scripts/agy-cmux-hook;
    executable = true;
  };

  # ── Global agent rules, hooks & skills (single source of truth fanned out per CLI) ──
  home.file.".gemini/config/AGENTS.md".source = ../configs/agents/AGENTS.md;
  home.file.".gemini/GEMINI.md".source = ../configs/agents/AGENTS.md;
  home.file.".claude/CLAUDE.md".source = ../configs/agents/AGENTS.md;
  home.file.".agents/AGENTS.md".source = ../configs/agents/AGENTS.md;

  # cmux rewrites ~/.gemini/config/hooks.json in place to inject its own hooks,
  # which replaces a Home Manager symlink and causes `.bak` clobber failures on
  # subsequent activations. Merge our top-level keys into a writable file instead
  # so declarative updates apply cleanly while preserving cmux's entries.
  home.activation.mergeGeminiHooks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ -z "''${DRY_RUN:-}" ]]; then
      target="$HOME/.gemini/config/hooks.json"
      managed="${../configs/agents/hooks.json}"
      mkdir -p "$(dirname "$target")"
      tmp=$(mktemp "$target.XXXXXX")
      if [[ -f "$target" ]] && ${pkgs.jq}/bin/jq -e 'type == "object"' "$target" >/dev/null 2>&1; then
        ${pkgs.jq}/bin/jq -s '.[0] + .[1]' "$target" "$managed" > "$tmp"
      else
        cp "$managed" "$tmp"
      fi
      chmod 0644 "$tmp"
      mv -f "$tmp" "$target"
    fi
  '';

  home.file.".gemini/config/skills" = {
    source = ../configs/agents/skills;
    recursive = true;
  };
  home.file.".claude/skills" = {
    source = ../configs/agents/skills;
    recursive = true;
  };
  home.file.".agents/skills" = {
    source = ../configs/agents/skills;
    recursive = true;
  };

  home.file."Library/Application Support/com.mitchellh.ghostty/config.ghostty".source =
    ../configs/ghostty;

  # ── SSH public keys ───────────────────────────────────────────────────────────
  # Public keys only (private keys live in Bitwarden). Used by IdentityFile with
  # IdentitiesOnly so ssh offers exactly one key from the agent.
  home.file.".ssh/johan@strutserver.pub".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIInO/K8gh5XrGBZJuJAHyQaKZ+HeD2FsvMnh2qtOCVLE
  '';
  home.file.".ssh/ansible.pub".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHdS7th7rmS5wUhTTRWdp3SaZ/69NrnQHuhPi9Wwc/pz
  '';
  home.file.".ssh/github.pub".text = "${githubPubKey}\n";
}
