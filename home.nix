{ config, pkgs, lib, inputs, ... }:

let
  spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.system};
in
{
  imports = [
	  inputs.spicetify-nix.homeManagerModules.default
    ./modules/email-accounts.nix
    ./modules/firefox.nix
  ];

  # Pin nixpkgs# to my version of nixpkgs so that e.g. nix run nixpkgs#SomeTool gives me the version I would get
  nix.registry.nixpkgs.flake = inputs.nixpkgs;

  # Install Home Manager
  programs.home-manager.enable = true;

  # Allow access to the GPU (needs to be expanded for NVidia: https://nix-community.github.io/home-manager/usage/gpu-non-nixos.html#sec-usage-gpu-non-nixos)
  targets.genericLinux.enable = true;

  ## BASIC SETTINGS
  home.username = "jamief";
  home.homeDirectory = "/home/jamief";
  home.stateVersion="26.05";

  ## SYMLINKS
  home.file = {
    ### Dotfiles ###
    ".zshrc".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.zshrc;
    ".zshenv".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.zshenv;
    ".zsh".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.zsh;
    ".vimrc".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.vimrc;
    ".latexmkrc".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.latexmkrc;
    ".dir_colors".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.dir_colors;
    ".config/alacritty".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.config/alacritty;
    ".config/albert".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.config/albert;
    ".config/cosmic".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/.dotfiles/.config/cosmic; # Config for COSMIC DE – comment out/delete if using another DE
    ### AppImages ### TODO: these can't be on Dropbox otherwise i have to sync Dropbox before anything else!
    ".local/bin/whatsapp.AppImage".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/Dropbox/appimages/whatsapp/whatsapp.AppImage;
    ".local/share/whatsapp/whatsapp.ico".source = config.lib.file.mkOutOfStoreSymlink /home/jamief/Dropbox/appimages/whatsapp/whatsapp.ico;
  };

  # Set default apps (doesn't use xdg.mimeApps since then home-manager owns the file and any other apps installed outside of nix that make changes are problematic)
  home.activation.setDefaultApps = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
  run ${pkgs.xdg-utils}/bin/xdg-mime default brave-browser.desktop \
    x-scheme-handler/http x-scheme-handler/https text/html x-scheme-handler/chrome application/x-extension-htm application/x-extension-html application/x-extension-shtml application/xhtml+xml application/x-extension-xhtml application/x-extension-xht x-scheme-handler/about
  run ${pkgs.xdg-utils}/bin/xdg-mime default thunderbird.desktop \
    x-scheme-handler/mailto
  run ${pkgs.xdg-utils}/bin/xdg-mime default emacsclient.desktop \
    text/plain text/x-tex text/x-bibtex
    '';

  # Set the user dirs so that file managers don't show e.g. "videos" or whatever other pointless dirs we don't want
  xdg.userDirs = {
    enable    = true;
    desktop   = "$HOME/Desktop";
    download  = "$HOME/Downloads";
    # Unwanted ones: point them at $HOME
    templates   = "$HOME";
    publicShare = "$HOME";
    documents   = "$HOME";
    music       = "$HOME";
    pictures    = "$HOME";
    videos      = "$HOME";
  };

  # Allow Home Manager to update the font cache
  fonts.fontconfig.enable = true;
  
  ## USER PACKAGES
  # List of packages without their own modules or where I'm not using the config options of the module
  home.packages = with pkgs; [
    zsh
    vim
    alacritty
    xclip
    git
    wl-clipboard
    tree
    tldr
    comma                     # launch sandboxed nix programs
    discord
    pdftk
    poppler-utils
    xournalpp
    # libreoffice             # ships with Pop!_OS
    texliveFull
    fastfetch
    pdfpc                     # presenter mode/toolkit for PDF slides
    superfile                 # amodern Ranger-like
    # perlPackages.LinuxInotify2   # Allows latexmk to use inotify to check files faster
    # dropbox                 # managing locally
    # albert                  # managing locally
    # omnissa-horizon-client
    # papers                    # Gnome Papers PDF viewer
    ## Python
    python3
    python3Packages.isort
    python3Packages.pytest
    pipenv
    ## Haskell
    haskellPackages.ghc
    haskellPackages.cabal-install
    haskellPackages.hoogle
    haskell-language-server
    ## Doom emacs requirements
    emacs-pgtk                 # native Wayland version
    fd
    ripgrep
    pandoc                     # for markdown compiling
    shellcheck
    #grip                      # deprecated
    nixfmt                     # formatting for nix
    zig                        # for building ghostel
    ## Fonts
    nerd-fonts.jetbrains-mono  # JetBrains Mono
    nerd-fonts.symbols-only
    # fira                       # Fira Sans -- Pop comes with its own version
    symbola
    source-sans
  ];

  # Extensions for Chromium browsers like Brave (IDs from Chrome Web Store URL)
  programs.chromium = {
    enable = true;
    package = pkgs.brave;
    extensions = [
      "fdjamakpfbbddfjaooikfcpapjohcfmg" # Dashlane
      "aapbdbdomjkkjkaonfhkkikfgjllcleb" # Google Translate
    ];
  };
  
  # Git settings
  programs.git = {
    enable = true;
    settings = {
      user.name = "Jamie Findlay";
      user.email = "jy.findlay@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = false;
    };
  };

  # Emacs
  # programs.emacs = {
  #   enable = true;
  #   package = pkgs.emacs-pgtk;
  # };
  # services.emacs = {
  #   enable = true;
  #   package = pkgs.emacs-pgtk;
  #   defaultEditor = true;
  # };

  home.sessionVariables = {
    EDITOR = "emacsclient -t -a ''";
    VISUAL = "emacsclient -c -a ''";
  };

  # # Temporary desktop entry because of COSMIC bug not throwing away %F: https://github.com/pop-os/cosmic-launcher/issues/461
  # xdg.desktopEntries.emacsclient = {
  #   name = "Emacs (Client)";
  #   genericName = "Text Editor";
  #   comment = "Edit text";
  #   exec = "emacsclient --alternate-editor= --create-frame --no-wait %F";
  #   icon = "emacs";
  #   terminal = false;
  #   categories = [ "Development" "TextEditor" ];
  #   startupNotify = true;
  #   settings = {
  #     StartupWMClass = "Emacs";
  #     Keywords = "emacsclient;";
  #   };
  #   mimeType = [
  #     "text/english"
  #     "text/plain"
  #     "text/x-makefile"
  #     "text/x-c++hdr"
  #     "text/x-c++src"
  #     "text/x-chdr"
  #     "text/x-csrc"
  #     "text/x-java"
  #     "text/x-moc"
  #     "text/x-pascal"
  #     "text/x-tcl"
  #     "text/x-tex"
  #     "application/x-shellscript"
  #     "text/x-c"
  #     "text/x-c++"
  #     "x-scheme-handler/org-protocol"
  #   ];
  # };

  # Starting the emacs daemon on login, rather than using a systemd service, which seems to cause problems with window styling.
  # TODO check this is still the case now we are properly importing home-manager session variables
  xdg.configFile."autostart/emacs-daemon.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Emacs daemon
    Icon=emacs
    Exec=/home/jamief/.nix-profile/bin/emacs --daemon
    NoDisplay=true
  '';

  # Adding a user desktop file that makes emacsclient clickable on the dock and keeps emacs windows under it
  xdg.dataFile."applications/emacs.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Emacs (Client)
    Icon=emacs
    Exec=emacsclient --create-frame --alternate-editor= %F
    Terminal=false
    Categories=Development;TextEditor;
    MimeType=text/plain;
    StartupWMClass=Emacs
'';

  # nix helper
  programs.nh = {
    enable = true;
    flake = "/home/jamief/nix-config/";
    clean.enable = true;
  };

  # Install Dropbox and run the daemon
  # services.dropbox.enable = true;

  # Python environment/package management
  programs.uv = {
    enable = true;
    settings = {
      python-preference = "only-managed";
    };
  };

  # Install and prettify Spotify
  programs.spicetify = {
    enable = true;
    enabledExtensions = with spicePkgs.extensions; [
      shuffle
      hidePodcasts
      popupLyrics
      #betterGenres # deprecated?
    ];
    theme = spicePkgs.themes.sleek;
    colorScheme = "Nord";
  };

  # Desktop entries
  xdg.desktopEntries = {
    whatsapp = {
      name = "WhatsApp";
      type = "Application";
      exec = "/home/jamief/.local/bin/whatsapp.AppImage";
      icon = "/home/jamief/.local/share/whatsapp/whatsapp.ico";
      terminal = false;
      categories = [ "Network" "InstantMessaging" ];
      settings = {
        StartupWMClass = "whatsapp-desktop-linux";
      };
    };
  };

  # Thunderbird
  systemd.user.sessionVariables = {
    MOZ_LEGACY_PROFILES = "1";
  };

  programs.thunderbird = {
    enable = true;
    # Empty stub: satisfies the option, installs nothing.
    # The real binary comes from Pop!_OS.
    package = pkgs.runCommand "thunderbird-system-0" { } "mkdir $out";
    profiles.main.isDefault = true;
    settings = {
      # Tell Thunderbird to load userChrome.css / userContent.css
      "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
    };
    profiles.main.userContent = '' @media (prefers-color-scheme: dark) {
    blockquote[type="cite"], blockquote[type="cite"] * { color: inherit
    !important; background-color: transparent !important; } } '';
  };

  # Use the GTK file picker to have access to my favourites
  xdg.configFile."xdg-desktop-portal/cosmic-portals.conf".text = ''
  [preferred]
  default=cosmic
  org.freedesktop.impl.portal.FileChooser=gtk
  '';

}
