{
  config,
  pkgs,
  pkgs-unstable,
  pkgs-brave,
  ...
}:
{
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  networking.networkmanager.enable = true;
  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  # Weekly cleanup: keep only the last 5 system generations, then garbage-collect the store
  nix.gc = {
    automatic = true;
    dates = "weekly";
  };
  systemd.services.nix-gc.preStart = ''
    ${config.nix.package}/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations +5
  '';
  # Hard-link identical files in the store to save space
  nix.settings.auto-optimise-store = true;
  system.stateVersion = "26.05";
  # Put ~/.local/bin on PATH (personal scripts symlinked from ~/src, e.g. scrcpy-hotspot)
  environment.localBinInPath = true;
  programs.nix-ld.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Toolbox's generated CLI scripts use a `#!/bin/bash` shebang, but NixOS
  # only provides /bin/sh by default.
  systemd.tmpfiles.rules = [
    "L+ /bin/bash - - - - ${pkgs.bash}/bin/bash"
  ];


  environment.etc."oh-my-bash".source = pkgs.fetchFromGitHub {
    owner = "ohmybash";
    repo = "oh-my-bash";
    rev = "44e931974d6083b3d3723213d0ff5c8d87909571";
    hash = "sha256-4ezVaCSfP2Dr+8et91avRgfg5QcJ0Q+BDb/j5L2Jirk=";
  };


  # Steam with Proton. The module also enables 32-bit graphics drivers
  # (hardware.graphics.enable32Bit) and the udev rules for controllers.
  # Valve's Proton versions are downloaded by Steam itself; proton-ge-bin
  # adds GE-Proton as an extra choice under a game's Compatibility settings.
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
  # Lets games request performance mode via `gamemoderun %command%`.
  programs.gamemode.enable = true;

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];
  fonts.fontconfig.defaultFonts.monospace = [ "JetBrainsMono Nerd Font" ];

  virtualisation.docker.enable = true;

  services.displayManager.gdm.enable = true;
  services.desktopManager.cosmic.enable = true;
  services.displayManager.defaultSession = "cosmic";

  nixpkgs.overlays = [
    (final: prev: {
      cosmic-workspaces-epoch = prev.cosmic-workspaces-epoch.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          patch -p1 -d "$NIX_BUILD_TOP/$(stripHash $cargoDeps)"/source-git-*/cosmic-client-toolkit-0.2.0 \
            < ${./patches/cctk-destroy-frame-first.patch}
        '';
      });
    })
  ];

  time.timeZone = "Europe/Copenhagen";

  i18n.defaultLocale = "en_DK.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "da_DK.UTF-8";
    LC_IDENTIFICATION = "da_DK.UTF-8";
    LC_MEASUREMENT = "da_DK.UTF-8";
    LC_MONETARY = "da_DK.UTF-8";
    LC_NAME = "da_DK.UTF-8";
    LC_NUMERIC = "da_DK.UTF-8";
    LC_PAPER = "da_DK.UTF-8";
    LC_TELEPHONE = "da_DK.UTF-8";
    LC_TIME = "da_DK.UTF-8";
  };

  services.xserver.xkb = {
    layout = "dk";
    variant = "";
  };

  console.keyMap = "dk-latin1";

  users.users."alex" = {
    isNormalUser = true;
    description = "alex";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
    packages = with pkgs; [
      onlyoffice-desktopeditors # Office suite for Word/Excel/PowerPoint documents
      pkgs-brave.brave # Web browser
      claude-code # Claude Code AI coding assistant CLI
      vscode # Code editor
      git # Version control
      scrcpy # Mirror and control an Android phone's screen from the desktop
      android-tools # adb/fastboot, used by scrcpy to connect to the phone
      nmap # scrcpy-hotspot uses it to find the phone's Wireless debugging port
      unzip # Extract .zip archives
      nodejs_24 # JavaScript runtime + npm for web projects
      github-desktop # GUI Git client for GitHub
      fsearch # Fast file-name search GUI (like "Everything" on Windows)
      flyctl # CLI for deploying apps to Fly.io
      fastfetch # Prints system info in the terminal
      gh # GitHub CLI (PRs, issues, auth)
      bun # Fast JavaScript runtime/bundler/package manager
      sqlite # SQLite CLI for inspecting local databases
      baobab # GNOME Disk Usage Analyzer
      zip # Create .zip archives
      zoom-us # Video meetings
      dotnet-sdk_10 # .NET 10 SDK for C# development
      # JetBrains IDE for .NET/C#.
      # Pinned to JetBrains' newer 2026.2.x patch: nixpkgs is stuck on 2026.2.4 (NixOS/nixpkgs#590447).
      # Remove once nixpkgs ships a newer Rider.
      (jetbrains.rider.overrideAttrs (old: {
        version = "2026.2.5.1";
        src = fetchurl {
          url = "https://download.jetbrains.com/rider/JetBrains.Rider-2026.2.5.1.tar.gz";
          hash = "sha256-VJ5iE9NoJUp+HYc017wg6ufuBSqJj1OiV+DGDuuJvK8=";
        };
        # The CVE is in the bundled .NET runtime, which nixpkgs replaces with its own (10.0.15)
        meta = old.meta // { knownVulnerabilities = [ ]; };
      }))
      jetbrains.webstorm # JetBrains IDE for JavaScript/TypeScript
      kdePackages.kdenlive # Video editor
      gcc # SYSTEM: C/C++ compiler for building native modules (npm node-gyp, Python packages)
      gnumake # SYSTEM: `make`, used by native builds alongside gcc
      python3 # Python interpreter for scripts
      enlightenment.terminology # Terminal emulator
      pkg-config # SYSTEM: locates C libraries/headers for native builds
      docker # Docker CLI (daemon itself comes from virtualisation.docker)
      docker-compose # Run multi-container setups from docker-compose.yml
      openssl # SYSTEM: crypto library + `openssl` CLI for certs/keys and native builds
      wl-clipboard # SYSTEM: wl-copy/wl-paste, Wayland clipboard access for CLI tools
      git-lfs # Git Large File Storage for repos with big binary files
      jdk8 # Java 8 JDK for older Java projects/tools
      jq # Query and format JSON in the terminal
      fzf # Fuzzy finder (Ctrl+R history search, file picking)
      zoxide # Smarter `cd` that jumps to frequently used directories
      copyq # Clipboard history manager (Super+V, see service below)
      nixd # Nix language server for editor completion/diagnostics
      nixfmt # Formatter for .nix files
      statix # Linter for Nix anti-patterns
      deadnix # Finds unused code in .nix files
      nh # Nicer wrapper for nixos-rebuild and garbage collection
    ];
  };

  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  # Keeps CopyQ's clipboard history running in the background so
  # `copyq toggle` (bound to Super+V in COSMIC's shortcuts) has a server
  # to talk to instead of starting cold on first press.
  systemd.user.services.copyq = {
    description = "CopyQ clipboard manager";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.copyq}/bin/copyq";
      Restart = "on-failure";
    };
  };

  environment.sessionVariables = {
    COSMIC_DATA_CONTROL_ENABLED = "1";
    # Run Rider (and other JBR-based JetBrains IDEs) on native Wayland
    # instead of XWayland.
    JDK_JAVA_OPTIONS = "-Dawt.toolkit.name=WLToolkit";
  };
}
