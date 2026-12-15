{
  config,
  lib,
  pkgs,
  ...
}: let
  sources = import ../npins;
  nixpkgs-unstable = import sources.nixpkgs-unstable {};
  firefoxPkgs = import sources.nixpkgs {
    inherit (pkgs.stdenv.hostPlatform) system;
  };
in {
  _module.args.nixpkgs-unstable = lib.mkDefault nixpkgs-unstable;

  imports = [
    ./wm/i3/wm.nix
    ./wm/cosmic/wm.nix
    ./wm/sway/wm.nix
    ./services/mx4ctl.nix
  ];

  programs.firefox = {
    enable = true;
    # Keep the browser on the release-channel build with standard CPU inference.
    package = firefoxPkgs.firefox.overrideAttrs (old: {
      makeWrapperArgs = old.makeWrapperArgs ++ [
        "--set" "MOZ_USE_XINPUT2" "1"
        "--set-default" "MOZ_ENABLE_WAYLAND" "1"
      ] ++ lib.optionals (config.host-info.gpu == "nvidia") [
        "--set" "LIBVA_DRIVER_NAME" "nvidia"
        "--set" "NVD_BACKEND" "direct"
        # Required by nvidia-vaapi-driver; limit the sandbox exception to Firefox.
        "--set" "MOZ_DISABLE_RDD_SANDBOX" "1"
      ];
    });
    # Reset both the former managed value and any saved about:config override.
    policies.Preferences = lib.mkIf (config.host-info.gpu == "nvidia") {
      "media.hardware-video-decoding.force-enabled".Status = "clear";
    };
    preferences = lib.mkIf (config.host-info.gpu == "nvidia") {
      "media.rdd-ffmpeg.enabled" = true;
      # Use the installed NVDEC-backed VA-API driver rather than Vulkan decoding.
      "media.hardware-video-decoding-vulkan.enabled" = false;
      "gfx.x11-egl.force-enabled" = true;
      "media.av1.enabled" = true;
    };
  };

  services.usbmuxd.enable = true;
  environment.variables = {
    VISUAL = "nvim";
    NPM_CONFIG_PREFIX = "$HOME/.npm-global";
    PLAYWRIGHT_BROWSERS_PATH = "${pkgs.playwright-driver.browsers}";
    PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
    PREFERRED_WM = "${config.host-info.preferred_wm}";
  };
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.
  networking.networkmanager.unmanaged = ["interface-name:ve-*"];
  networking.networkmanager.plugins = with pkgs; [
    networkmanager-openvpn
  ];
  networking.extraHosts = ''
    127.0.0.1 crm.lemon.internal
    127.0.0.1 api-crm.lemon.internal
    127.0.0.1 api.frisbo.internal
    127.0.0.1 superadmin.frisbo.internal
    127.0.0.1 api-merchant.frisbo.internal
    127.0.0.1 merchant.frisbo.internal
    127.0.0.1 api-admin.frisbo.internal
    127.0.0.1 admin.frisbo.internal
    127.0.0.1 api-fc.frisbo.internal
    127.0.0.1 task.frisbo.internal
    127.0.0.1 status.frisbo.internal
    127.0.0.1 beta.frisbo.internal
    127.0.0.1 dashboard.frisbo.internal
    127.0.0.1 rmq.frisbo.internal
    100.127.121.86 ai.me
    100.127.121.86 registry.stoica-marcu.ro
    127.0.0.1 auth.ocrasig.local
    127.0.0.1 app.ocrasig.local
    127.0.0.1 traefik.ocrasig.local
  '';
  # Set your time zone.
  time.timeZone = "Europe/Bucharest";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  nix.settings.experimental-features = ["nix-command" "flakes"];
  nix.settings.sandbox = true;
  nix.settings.trusted-public-keys = [
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
  ] ++ lib.optionals (config.host-info.gpu == "nvidia") [
    "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
  ];
  nix.settings.substituters = [
    "https://nix-community.cachix.org"
    "https://cache.flox.dev"
  ] ++ lib.optionals (config.host-info.gpu == "nvidia") [
    "https://cache.nixos-cuda.org"
  ];
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkbOptions in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;
  services.tailscale.enable = true;

  # Configure keymap in X11
  # services.xserver.layout = "us,ro";
  # services.xserver.xkbVariant = ",std";
  # services.xserver.xkbOptions = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  services.fwupd.enable = true;
  virtualisation = {
    podman = {
      enable = true;
      dockerCompat = false;
    };
    docker = {
      package = nixpkgs-unstable.docker;
      enable = true;
      enableOnBoot = false;
      daemon.settings = {
        insecure-registries = ["registry.stoica-marcu.ro"];
      };
    };
    # vswitch = {
    #   enable = true;
    #   resetOnStart = true;
    # };
    # 
    # oci-containers = {
    #   backend = "docker";
    #   containers = {
    #     jupyter = {
    #       image = "quay.io/jupyter/base-notebook";
    #       cmd = ["start-notebook.py" "--NotebookApp.token='mumstheword'"];
    #       volumes = [
    #         "jupyter-data:/home/jovyan/work"
    #       ];
    #       ports = [
    #         "8889:8888"
    #       ];
    #     };
    #   };
    # };
  };

  # Enable sound.
  # sound.enable = true;
  # hardware.pulseaudio.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.rtkit.enable = true;
  services.udisks2.enable = true;
  services.blueman.enable = config.host-info.preferred_wm != "sway";
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  services.tumbler.enable = true;
  services.gvfs = {
    enable = true;
    package = lib.mkForce pkgs.gvfs;
  };
  hardware.keyboard.qmk.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with 'passwd'.
  users.users.flow = {
    isNormalUser = true;
    extraGroups = ["wheel" "networkmanager" "video" "docker" "incus-admin" "libvirtd" "kvm" "libvirt"]; # Enable 'sudo' for the user.
  };
  home-manager.extraSpecialArgs = {
    inherit (config) host-info;
    inherit (config) home-manager;
    inherit nixpkgs-unstable;
  };
  home-manager.users.flow = import ./flow.nix;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs;
    [
      # niv for dependency management
      teams-for-linux
      slack
      # nodejs
      nodejs
      corepack
      playwright-test
      # zot
      (nixpkgs-unstable.callPackage ./packages/sqlit.nix {})
      nixpkgs-unstable.npins
      alacritty
      # networking
      dig
      bc
      # k8s
      kind
      kubernetes-helm
      # others
      natscli
      clang-tools
      tmux
      lsof
      pstree
      util-linux
      python3
      python3Packages.pip
      vim
      libva-utils
      wget
      remmina
      marktext
      dvdplusrwtools
      cdrtools
      openjdk17
      # browsers
      # chromium
      # utils
      _7zz
      gnome-calculator
      xournalpp
      tree
      powertop
      # stremio
      vlc
      obs-studio
      gcr_3
      xdg-utils
      coreutils
      moreutils
      e2fsprogs
      unzip
      virt-viewer
      quickemu
      cifs-utils
      libsecret
      appimage-run
      seabird
      nixos-container
    ]
    ++ lib.optionals (config.networking.hostName != "onix") [ android-studio lutris ]
    ++ lib.optionals (config.host-info.preferred_wm != "sway") [ mission-center ]
    ++ (
      if (config.host-info.gpu == "nvidia")
      then [cudatoolkit nvtopPackages.nvidia]
      else []
    )
    ++ (
      if (config.host-info.preferred_wm == "i3")
      then [sx]
      else []
    );

  # Keep Qt's desktop tools on onix without exposing its Android helpers.
  environment.extraSetup = lib.mkIf (config.networking.hostName == "onix") ''
    rm -f "$out/bin/androiddeployqt" "$out/bin/androiddeployqt6" "$out/bin/androidtestrunner"
  '';

  # enable CUDA when on nvidia hardware
  nixpkgs.config.cudaSupport = config.host-info.gpu == "nvidia";

  programs.extra-container.enable = true;
  programs.nix-ld.enable = true;
  programs.mosh.enable = true;
  programs.seahorse.enable = true;
  programs.gamemode.enable = true;
  programs.steam = {
    enable = true;
    protontricks.enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
  };
  programs.dconf.enable = true;
  programs.xfconf.enable = true;
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  security.polkit.enable = true;
  security.pam.services.swaylock = lib.mkIf (config.host-info.preferred_wm == "sway") {
    text = "auth include login";
  };
  xdg = {
    mime = {
      enable = true;
      addedAssociations = {
        "application/pdf" = "org.gnome.Evince.desktop";
        "image/png" = "org.xfce.ristretto.desktop";
        "image/jpg" = "org.xfce.ristretto.desktop";
      };
      defaultApplications = {
        "application/pdf" = "org.gnome.Evince.desktop";
        "image/png" = "org.xfce.ristretto.desktop";
        "image/jpg" = "org.xfce.ristretto.desktop";
      };
    };
    portal = {
      enable = true;
      config.common.default = "*";
      extraPortals = with pkgs; [
        xdg-desktop-portal-wlr
        xdg-desktop-portal-gtk
      ];
      wlr = {
        enable = true;
        settings.screencast = {
          chooser_type = "dmenu";
          chooser_cmd = "${pkgs.fuzzel}/bin/fuzzel --dmenu";
        };
      };
    };
  };
  # steam
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "teams-for-linux"
      "stremio-shell"
      "stremio-server"
      "android-studio"
      "android-studio-stable"
      # Add additional package names here
      "corefonts"
      "steam"
      "steam-original"
      "steam-run"
      "steam-unwrapped"
      "terraform"
      "slack"
      "mongodb-compass"
      "spotify"
      "blender"
      "phpstorm"
      # NVIDIA proprietary drivers
      "nvidia-kernel-modules"
      "nvidia-persistenced"
      "nvidia-x11"
      "nvidia-settings"
    ] || (config.host-info.gpu == "nvidia" && pkgs._cuda.lib.allowUnfreeCudaPredicate pkg);
  nixpkgs.config.packageOverrides = pkgs: {
    steam = pkgs.steam.override {
      extraArgs = "-pipewire";
      extraPkgs = pkgs:
        with pkgs; [
          libxcursor
          libxi
          libxinerama
          libxscrnsaver
          libpng
          libpulseaudio
          libvorbis
          stdenv.cc.cc.lib
          libkrb5
          keyutils
        ];
    };
  };
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.inconsolata
    nerd-fonts.caskaydia-cove
    nerd-fonts.droid-sans-mono
    nerd-fonts.iosevka-term
    nerd-fonts.meslo-lg
    corefonts
    cantarell-fonts
    ubuntu-sans
    twitter-color-emoji
    source-code-pro
    gentium
    jigmo
  ];
  fonts.fontconfig.defaultFonts = {
    serif = ["Gentium Plus"];
    sansSerif = ["Droid Sans Mono"];
    monospace = ["Inconsolata Nerd Font Mono"];
    emoji = ["Twitter Color Emoji"];
  };
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:
  hardware.sane.enable = true;
  programs.nano.defaultEditor = false;
  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
  programs.git = {
    enable = true;
    lfs.enable = true;
    config.core.editor = "nvim";
  };
  services.flatpak.enable = true;
  services.ipp-usb.enable = true;

  services.printing.enable = true;
  services.printing.drivers = [
    pkgs.gutenprint
    pkgs.hplip
    pkgs.brlaser
    pkgs.splix
  ];

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
    settings.publish = {
      disable-publishing = lib.mkDefault false;
      disable-user-service-publishing = lib.mkDefault false;
      publish-addresses = lib.mkDefault true;
    };
  };
  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = true;
    settings.X11Forwarding = true;
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;
  boot.enableContainers = true;
}
