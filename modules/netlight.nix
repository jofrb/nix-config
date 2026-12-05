_:

let
  netlightGitlabPubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDZHjbHuEzQd9mkvXi5XyVSK6ly5NbDf8R6vigAmQ/YU";
in
{
  # ── Netlight profile ─────────────────────────────────────────────────────────
  # Extends base (see flake.nix) with work-specific additions.
  homebrew.casks = [
    "freecad"
  ];

  home-manager.users.froeb =
    { config, ... }:
    let
      netlightIdentity = {
        user = {
          email = "jfro@netlight.com";
          signingKey = "${config.home.homeDirectory}/.ssh/netlight-gitlab.pub";
        };
      };
    in
    {
      # Netlight GitLab public key (private key lives in Bitwarden).
      home.file.".ssh/netlight-gitlab.pub".text = "${netlightGitlabPubKey}\n";

      # Work Git identity & signing key for Netlight GitLab remotes.
      # TODO: tighten the remote URL pattern once the exact GitLab host is confirmed.
      programs.git = {
        signing.allowedSigners = ''
          jfro@netlight.com namespaces="git" ${netlightGitlabPubKey}
        '';
        includes = [
          {
            condition = "hasconfig:remote.*.url:git@*netlight*:*/**";
            contents = netlightIdentity;
          }
          {
            condition = "hasconfig:remote.*.url:**/*netlight*/**";
            contents = netlightIdentity;
          }
        ];
      };
    };
}
