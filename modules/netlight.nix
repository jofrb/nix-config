_:

{
  # ── Netlight profile ─────────────────────────────────────────────────────────
  # Extends base (see flake.nix) with work-specific additions.
  homebrew.casks = [
    "freecad"
  ];

  # Netlight GitLab public key (private key lives in Bitwarden).
  home-manager.users.froeb.home.file.".ssh/netlight-gitlab.pub".text = ''
    ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDZHjbHuEzQd9mkvXi5XyVSK6ly5NbDf8R6vigAmQ/YU
  '';
}
