{
  pkgs,
  lib,
  ...
}:

let
  amoExtension =
    slug: extra:
    {
      installation_mode = "force_installed";
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
    }
    // extra;
in
{
  # ── Zen Browser ──────────────────────────────────────────────────────────────
  # Binary is installed via Homebrew (`modules/homebrew.nix`). Since Zen is
  # Gecko-based, macOS enterprise policies under `app.zen-browser.zen` let us
  # declaratively preinstall and auto-update AMO extensions while leaving Zen's
  # native profiles, Spaces, and UI untouched.
  targets.darwin.defaults = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    "app.zen-browser.zen" = {
      EnterprisePoliciesEnabled = true;

      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;
      # Mozilla's Preferences policy does not allowlist `services.sync.*`, so
      # disabling Mozilla Accounts is the declarative way to guarantee native
      # bookmark sync never conflicts with Floccus.
      DisableFirefoxAccounts = true;
      OfferToSaveLogins = false;
      PasswordManagerEnabled = false; # Bitwarden handles credentials
      AutofillCreditCardEnabled = false;

      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        MoreFromMozilla = false;
      };

      ExtensionSettings = {
        "*".installation_mode = "allowed";

        # uBlock Origin — ad & tracker blocker
        "uBlock0@raymondhill.net" = amoExtension "ublock-origin" {
          default_area = "navbar";
          private_browsing = true;
        };

        # Bitwarden — password manager
        "{446900e4-71c2-419f-a6a7-df9c091e268b}" = amoExtension "bitwarden-password-manager" {
          default_area = "navbar";
          private_browsing = true;
        };

        # Multi-Account Containers — isolated workspaces/cookies
        "@testpilot-containers" = amoExtension "multi-account-containers" {
          default_area = "menupanel";
        };

        # Temporary Containers — disposable container tabs
        "{c607c8df-14a7-4f28-894f-29e8722976af}" = amoExtension "temporary-containers" {
          default_area = "navbar";
        };

        # SponsorBlock — skip YouTube sponsor segments
        "sponsorBlocker@ajay.app" = amoExtension "sponsorblock" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # Unhook — distraction-free YouTube (hides Shorts/recommendations/feed)
        "myallychou@gmail.com" = amoExtension "youtube-recommended-videos" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # DeArrow — replaces clickbait YouTube titles & thumbnails
        "deArrow@ajay.app" = amoExtension "dearrow" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # SocialFocus — hide distractions across social media sites
        "{26b4f076-089c-4c69-8497-44b7e5c9faef}" = amoExtension "socialfocus" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # LeechBlock NG — time-limit & block distracting sites
        "leechblockng@proginosko.com" = amoExtension "leechblock-ng" {
          default_area = "navbar";
          private_browsing = true;
        };

        # Dark Reader — dark mode for websites
        "addon@darkreader.org" = amoExtension "darkreader" {
          default_area = "navbar";
          private_browsing = true;
        };

        # Consent-O-Matic — auto-rejects GDPR cookie banners
        "gdpr@cavi.au.dk" = amoExtension "consent-o-matic" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # ClearURLs — strips tracking query parameters from URLs
        "{74145f27-f039-47ce-a470-a662b129930a}" = amoExtension "clearurls" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # Vimium — vim-style keyboard navigation
        "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = amoExtension "vimium-ff" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # Web Archives — view archived snapshots of web pages
        "{d07ccf11-c0cd-4938-a265-2a4d6ad01189}" = amoExtension "view-page-archive" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # NopeCHA — automated CAPTCHA solver
        "{2f67aecb-5dac-4f76-9378-0ac4f2bedc9c}" = amoExtension "noptcha" {
          default_area = "menupanel";
          private_browsing = true;
        };

        # Floccus — decoupled bookmark sync (Linkwarden backend on strutserver)
        "floccus@handmadeideas.org" = amoExtension "floccus" {
          default_area = "menupanel";
        };

        # Linkwarden — clip & archive webpages into Linkwarden
        "jordanlinkwarden@gmail.com" = amoExtension "linkwarden" {
          default_area = "navbar";
        };
      };
    };
  };
}
