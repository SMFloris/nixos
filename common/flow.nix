{
  pkgs,
  lib,
  host-info,
  nixpkgs-unstable,
  ...
}:

let
  personalCodex = pkgs.writeShellScriptBin "codex-personal" ''
    cd "$HOME/Dropbox/Personal" || exit 1
    export CODEX_HOME="$HOME/.codex-lemon"
    export NIXOS_OZONE_WL=1
    # A path alone can register the folder without selecting it in the composer.
    url="codex://new?mode=codex&path=$PWD"
    db="$CODEX_HOME/state_5.sqlite"
    if [ -f "$db" ]; then
      project=$(${pkgs.sqlite}/bin/sqlite3 -readonly "$db" \
        "SELECT project_id FROM project_roots WHERE path = '$PWD' LIMIT 1" 2>/dev/null)
      if [[ "$project" =~ ^[a-fA-F0-9-]{36}$ ]]; then
        url="$url&projectId=$project"
      fi
    fi
    exec ${pkgs.chatgpt}/bin/chatgpt --class=CodexPersonal "$url"
  '';

  lcodex = pkgs.writeShellScriptBin "lcodex" ''
    export PATH="$HOME/.npm-global/bin:$PATH"
    exec env TERMINAL=alacritty CODEX_HOME=/home/flow/.codex-lemon BROWSER=firefox codex "$@"
  '';

  # COSMIC is not recognized by Electron's automatic keychain detection.
  mongodbCompass = pkgs.symlinkJoin {
    name = "mongodb-compass-keyring";
    paths = [ (pkgs.callPackage ./packages/mongodb-compass.nix { }) ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram "$out/bin/mongodb-compass" \
        --add-flags "--ignore-additional-command-line-flags --password-store=gnome-libsecret"
    '';
  };
  mx4ctl = pkgs.callPackage ./packages/mx4ctl.nix { };
  mx4ctlServicePath = lib.makeBinPath (with pkgs; [
    alacritty
    alsa-utils
    brightnessctl
    dbus
    libnotify
    systemd
    wireplumber
    xdotool
    xprop
  ]);
in
{
  imports = [
    ./wm/i3/i3.nix
    ./wm/sway/sway.nix
    ./wm/cosmic/cosmic.nix
    ./services/compose-morning-stop.nix
    ./services/odak.nix
    ./neonix-hm-module.nix
  ];
  home.stateVersion = "25.11";
  home.sessionVariables = {
    TERMINAL = "alacritty";
    EDITOR = "nvim";
    VISUAL = "nvim";
  };
  fonts.fontconfig.enable = true;

  xdg = {
    enable = true;
    configFile."xdg-terminals.list".text = "Alacritty.desktop\n";
    desktopEntries.lcodex = {
      name = "Codex CLI";
      comment = "Open lcodex in Alacritty";
      icon = "Alacritty";
      exec = "${pkgs.alacritty}/bin/alacritty --title Codex -e ${lcodex}/bin/lcodex";
      terminal = false;
      categories = [ "Development" ];
    };
    desktopEntries.codex-personal = {
      name = "Codex Personal";
      exec = "${personalCodex}/bin/codex-personal";
      icon = "chatgpt";
      terminal = false;
      categories = [ "Development" ];
    };
    configFile."mx4ctl/config.ini" = {
      source = ./services/mx4ctl.ini;
      force = true;
    };
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.neonix = {
    enable = true;
    package = pkgs.neovim-unwrapped;
    configPath = ./nvim;

    packageSets = {
      inherit pkgs;
      unstable = nixpkgs-unstable;
    };

    extraPackages = with pkgs; [
      ripgrep
      fd
      tree-sitter
      lcodex
      (texliveBasic.withPackages (ps: [ ps.latexmk ps.latexindent ]))
      (python312.withPackages (ps: [ ps.pydantic ps.pytest ]))
      (callPackage ./packages/c3-lsp.nix { c3c = nixpkgs-unstable.c3c; })
      (callPackage ./packages/c3fmt.nix {})
      (callPackage ./packages/phpantom-lsp.nix {})
    ];

    packageManagers = {
      npm.enable = true;
      cargo.enable = true;
      composer.enable = true;
    };

    healthCheck.enable = true;
  };

  programs.neovim = {
    viAlias = true;
    withRuby = true;
    withPython3 = true;
  };

  systemd.user.services.mx4ctl = {
    Unit = {
      Description = "MX Master 4 haptics and extras daemon";
      After = [ "graphical-session.target" ];
    };
    Service = {
      Environment = "PATH=${mx4ctlServicePath}";
      ExecStart = "${mx4ctl}/bin/mx4ctl daemon";
      Restart = "on-failure";
      RestartSec = 5;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "chatgpt"
      "chatgpt-primary-runtime"
      "teams-for-linux"
      "terraform"
      "mongodb-compass"
      "spotify"
    ];

  home.packages = with pkgs;
    [
      chatgpt
      personalCodex
      mx4ctl
      tldr
      # neovim
      ripgrep
      fd
      lua-language-server
      rust-analyzer-unwrapped
      lazygit
      black
      lcodex
      (writeShellScriptBin "wcodex" ''
        exec env TERMINAL=alacritty CODEX_HOME=/home/flow/.codex-work codex "$@"
      '')
      (writeShellScriptBin "tnvim" ''
        tmp_dir="$(${coreutils}/bin/mktemp -d --tmpdir tnvim.XXXXXX)"
        printf '%s\n' '#!/usr/bin/env bash' > "$tmp_dir/tmp.sh"
        exec nvim "$tmp_dir/tmp.sh"
      '')
      # programming
      k9s
      go
      php
      phpPackages.composer
      tmux
      gcr_3
      cargo
      nixpkgs-unstable.c3c
      git
      gcc
      fzf
      nixpkgs-unstable.godot
      # utils cli
      bc
      jq
      yq-go
      pciutils
      usbutils
      libmbim
      gnome-sound-recorder
      dbus
      fastfetch
      tigervnc
      easyocr
      # clouds
      terraform
      kubectl
      kustomize
      doctl
      mysql-workbench
      mongodbCompass
      appimage-run
      awscli2
      google-cloud-sdk-gce
      # utils gui
      nixpkgs-unstable.yaak
      ipe
      bruno
      evince
      insomnia
      system-config-printer
      meld
      octave
      libreoffice
      # media
      blender
      gimp
      # sync
      maestral
      maestral-gui
      # fun
      gamescope
      spotify
      # keyboard
      ttyper
      wev
      vial
      qmk
      # extra
      gnome-disk-utility
      simple-scan
      qbittorrent
      halloy
    ]
    ++ lib.optionals (host-info.preferred_wm != "sway") [ btop calcurse networkmanagerapplet pavucontrol ]
    ++ (
      if (host-info.ai_enabled)
      then []
      else []
    )
    ++ (
      if (host-info.gpu == "nvidia")
      then []
      else []
    );
  home.activation.commonDirs = lib.hm.dag.entryAfter ["writeBoundary"] ''
    mkdir -p "$HOME/.npm-global"
    mkdir -p "$HOME/.local/bin"
  '';

  home.keyboard = {
    layout = "us,ro";
    options = ["grp:alt_shift_toggle"];
  };

  home.file.".bashrc".source = ./bashrc;
}
