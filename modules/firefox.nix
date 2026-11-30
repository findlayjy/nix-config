# firefox.nix — Home Manager module for a hardened, ad-free Firefox
#
# Import from home.nix:   imports = [ ./firefox.nix ];
# Needs the `firefox-addons` flake input, with `inputs` passed in through
# extraSpecialArgs (see flake.nix).
#
# There are two layers here:
#   • policies  → browser-wide enterprise policies (policies.json). HM bakes them
#                 into a wrapped nixpkgs Firefox, so they only apply to *this*
#                 Firefox, not Pop!_OS's system one. Policies can be locked.
#   • profiles  → per-profile prefs (user.js), search engines and extensions.
#
# Extensions come from rycee's NUR add-on set: Nix fetches each .xpi with a
# hash and drops it into the profile. They're pinned by flake.lock (a rollback
# rolls them back too) and only change when you `nix flake update`. uBlock
# Origin still downloads its filter lists itself at runtime, so most YouTube
# fixes arrive even while the extension is pinned.
#
# Browse the available add-ons:
#   nix flake show gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons
# or search https://nur.nix-community.org/repos/rycee/

{ pkgs, inputs, ... }:

let
  addons = (pkgs.extend inputs.firefox-addons.overlays.default).firefox-addons;
in
{
  programs.firefox = {
    enable = true;
    # package = pkgs.firefox;   # default; policies need a nixpkgs build

    ##########################################################################
    # POLICIES (browser-wide)
    # Reference: https://mozilla.github.io/policy-templates/
    # Check what applied at about:policies
    ##########################################################################
    policies = {
      # --- Mozilla data collection ---
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DisablePocket = true;               # harmless if Pocket no longer exists

      # --- Quiet the UI ---
      DontCheckDefaultBrowser = true;
      NoDefaultBookmarks = true;
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";

      FirefoxHome = {
        SponsoredTopSites = false;
        SponsoredPocket = false;
        Pocket = false;
        Locked = false;
      };

      FirefoxSuggest = {
        SponsoredSuggestions = false;
        ImproveSuggest = false;
        WebSuggestions = false;
        Locked = false;
      };

      UserMessaging = {
        ExtensionRecommendations = false;
        FeatureRecommendations = false;
        MoreFromMozilla = false;
        SkipOnboarding = true;
        Locked = false;
      };

      # --- AI features (Firefox 149+) ---
      # Block everything by default but keep Translations, which run locally.
      # Locking "Default" would lock every individual control too, so it's
      # left unlocked.
      AIControls = {
        Default      = { Value = "blocked";   Locked = false; };
        Translations = { Value = "available"; Locked = false; };
      };

      # --- Tracking protection & HTTPS ---
      EnableTrackingProtection = {
        Value = true;
        Cryptomining = true;
        Fingerprinting = true;
        EmailTracking = true;
        Locked = false;
      };
      HttpsOnlyMode = "enabled";

      # --- Per-extension policy tweaks (installation itself is done by NUR) ---
      ExtensionSettings = {
        # Let uBO run in private windows. If it still shows as off there,
        # toggle "Run in Private Windows" once in about:addons.
        "uBlock0@raymondhill.net" = {
          installation_mode = "allowed";
          private_browsing = true;
        };

        # Fallback for an add-on that isn't in NUR: force-install it from AMO.
        # The ID shows in about:support → Add-ons; the slug ends its AMO URL.
        # "<addon-id>" = {
        #   install_url = "https://addons.mozilla.org/firefox/downloads/latest/<slug>/latest.xpi";
        #   installation_mode = "force_installed";
        # };
      };

      # --- uBlock Origin settings, declared ---
      # These reach uBO through Firefox's managed storage, so they work however
      # uBO was installed. toOverwrite.filterLists *replaces* uBO's list
      # selection on each start, so add new lists here, not in the dashboard.
      # The first block is uBO's stock defaults. Unknown IDs are just ignored.
      "3rdparty".Extensions."uBlock0@raymondhill.net".toOverwrite.filterLists = [
        "user-filters"
        "ublock-filters"
        "ublock-badware"
        "ublock-privacy"
        "ublock-quick-fixes"
        "ublock-unbreak"
        "easylist"
        "easyprivacy"
        "urlhaus-1"
        "plowe-0"
        # Optional extras: cookie-banner hiding
        "fanboy-cookiemonster"
        "ublock-cookies-easylist"
      ];
    };

    ##########################################################################
    # PROFILE (per-profile prefs = about:config, search, extensions)
    ##########################################################################
    profiles.default = {
      id = 0;
      isDefault = true;

      extensions.packages = with addons; [
        ublock-origin
        sponsorblock
        dashlane
        # Add others by their NUR attribute name
      ];

      settings = {
        # Enable Nix-installed add-ons automatically. Without this, Firefox
        # treats them as "sideloaded" and leaves them disabled.
        "extensions.autoDisableScopes" = 0;

        # Strict Enhanced Tracking Protection (rarely breaks a site; the
        # shield icon in the URL bar toggles it per-site)
        "browser.contentblocking.category" = "strict";

        # Send the Global Privacy Control signal
        "privacy.globalprivacycontrol.enabled" = true;

        # Open file dialogs through xdg-desktop-portal, so they follow your
        # cosmic-portals.conf (currently the GTK picker, with your favourites)
        "widget.use-xdg-desktop-portal.file-picker" = 1;

        # Restore the previous session on startup (Brave-like). Delete if unwanted.
        "browser.startup.page" = 3;

        # Optional: vertical tabs / new sidebar
        # "sidebar.revamp" = true;
        # "sidebar.verticalTabs" = true;
      };

      # Search engines (HM 25.05+ uses engine *ids* such as "ddg", "google")
      search = {
        force = true;          # HM owns search.json.mozlz4; required
        default = "ddg";
        privateDefault = "ddg";

        engines = {
          bing.metaData.hidden = true;

          nix-packages = {
            name = "Nix Packages";
            urls = [{
              template = "https://search.nixos.org/packages";
              params = [
                { name = "channel"; value = "unstable"; }
                { name = "query";   value = "{searchTerms}"; }
              ];
            }];
            definedAliases = [ "@np" ];
          };

          home-manager-options = {
            name = "Home Manager Options";
            urls = [{
              template = "https://home-manager-options.extranix.com/";
              params = [
                { name = "release"; value = "master"; }
                { name = "query";   value = "{searchTerms}"; }
              ];
            }];
            definedAliases = [ "@hm" ];
          };
        };
      };
    };
  };
}
