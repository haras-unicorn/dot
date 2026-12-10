# NOTE: https://github.com/nix-community/nur-combined/blob/master/repos/rycee/pkgs/firefox-addons/addons.json

{
  self.nixpkgs.config.allowUnfreePackageNames = [
    "youtube-recommended-videos"
  ];

  self.homeModules.librewolf.value =
    {
      pkgs,
      osConfig,
      lib,
      config,
      ...
    }:
    let
      hardware = osConfig.dot.hardware;

      finalPackage = config.programs.librewolf.finalPackage;

      searchUrl = osConfig.dot.search.url;

      textareaCacheId = "textarea-cache-lite@wildsky.cc";
      textarea-cache = pkgs.stdenvNoCC.mkDerivation {
        name = "textarea-cache";
        version = "5.0.7";

        src = pkgs.fetchurl {
          url = "https://addons.mozilla.org/firefox/downloads/file/4581492/textarea_cache-5.0.7.xpi";
          hash = "sha256-YIPRyyYXfHC01IUSJT5ne6/QyP6ginG2JOYWcENT7Ng=";
        };

        dontUnpack = true;

        passthru.addonId = textareaCacheId;

        installPhase = ''
          install -Dm644 $src \
            $out/share/mozilla/extensions/{ec8030f7-c20a-464f-9b0e-13a3a9e97384}/${textareaCacheId}.xpi
        '';

        meta = {
          description = "Saves textarea content automatically for recovery";
          homepage = "https://addons.mozilla.org/en-US/firefox/addon/textarea-cache/";
          license = lib.licenses.mit;
          platforms = lib.platforms.all;
        };
      };

      privateWindowExtensions = [
        pkgs.nur.repos.rycee.firefox-addons.ublock-origin
        pkgs.nur.repos.rycee.firefox-addons.darkreader
        pkgs.nur.repos.rycee.firefox-addons.vimium-c
        pkgs.nur.repos.rycee.firefox-addons.i-dont-care-about-cookies
        pkgs.nur.repos.rycee.firefox-addons.youtube-recommended-videos
        textarea-cache
      ];

      passwordManagerExtensions = [
        pkgs.nur.repos.rycee.firefox-addons.bitwarden
        pkgs.nur.repos.rycee.firefox-addons.keepassxc-browser
      ];

      extensions = {
        force = true;
        settings = {
          "vimium-c@gdh1995.cn".settings = {
            searchUrl = "${searchUrl}/?q=$s";
          };
        };
        packages = privateWindowExtensions ++ passwordManagerExtensions;

      };

      search = {
        force = true;
        default = "dot-search";
        privateDefault = "dot-search";
        engines = {
          dot-search = {
            name = "dot search";
            urls = [
              {
                template = "${searchUrl}?q={searchTerms}";
              }
            ];
          };
        };
      };

      settings = {
        "privacy.clearOnShutdown.cookies" = false;
        "privacy.clearOnShutdown.sessions" = false;
        "privacy.clearOnShutdown.siteSettings" = false;
        "privacy.clearOnShutdown.history" = false;
        "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
        "privacy.clearOnShutdown_v2.siteSettings" = false;
        "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = false;
        "keyword.URL" = "${searchUrl}/?q=%s";
        "browser.startup.homepage" = searchUrl;
        # NOTE: enables the extensions below without asking
        "extensions.autoDisableScopes" = 0;
      };

      profiles = [
        "personal"
        "work"
        "alternative"
      ];
    in
    lib.mkIf hardware.browser {
      dot.programs.browser.package = finalPackage;

      stylix.targets.librewolf = {
        profileNames = profiles;
        firefoxGnomeTheme.enable = true;
      };

      programs.librewolf = {
        enable = true;
        package = pkgs.librewolf;
        inherit settings;
        policies.ExtensionSettings = builtins.listToAttrs (
          builtins.map (extension: {
            name = extension.addonId;
            value.private_browsing = true;
          }) privateWindowExtensions
        );
        profiles = builtins.listToAttrs (
          lib.imap0 (id: name: {
            inherit name;
            value = {
              inherit
                name
                id
                extensions
                search
                ;
              isDefault = id == 0;
            };
          }) profiles
        );
      };

      xdg.desktopEntries = builtins.listToAttrs (
        builtins.map (name: {
          inherit name;
          value = {
            name = "LibreWolf (${name})";
            exec = "${lib.getExe finalPackage} -P ${name}";
            terminal = false;
          };
        }) (builtins.tail profiles)
      );
    };
}
