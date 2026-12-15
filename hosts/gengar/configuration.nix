# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running `nixos-help`).

{ config, pkgs, lib, ... }:

let
  sources = import ./npins;
  nixpkgs = sources.nixpkgs;
  nixpkgs-unstable = sources.nixpkgs-unstable;
  home-manager = sources.home-manager;
  kernelPkgs = import sources.nixpkgs-kernel {
    system = pkgs.stdenv.hostPlatform.system;
  };

  fccUnlockScript = pkgs.writeScript "fcc-unlock.sh" ''
     #!/run/current-system/sw/bin/bash
     dbus_path=$1
     shift
     ports=("$@")
     for port in "''${ports[@]}"; do
       if [[ $port =~ mbim ]]; then
         device="/dev/$port"
         mbimcli -p -d "$device" -v --quectel-set-radio-state=on
         break
       fi
     done
   '';
in

{

  nix.nixPath = [
    "nixpkgs=${nixpkgs}"
    "nixos-unstable=${nixpkgs-unstable}"
    "home-manager=${home-manager}"
    "nixos-config=/etc/nixos/configuration.nix"
  ];

  imports =
    [
      ./common/common.nix
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
      "${home-manager}/nixos"
    ];

  environment.variables = {
    WINIT_X11_SCALE_FACTOR = "1.2";
  };
  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use the pinned kernel fix while keeping userspace on the regular nixpkgs pin.
  boot.kernelPackages = lib.mkForce kernelPkgs.linuxPackages_latest;
  # Preserve the boot defaults used by the pinned kernel before NixOS 26.11.
  hardware.deviceTree.enable = kernelPkgs.stdenv.hostPlatform.linux-kernel.DTB or false;
  system.boot.loader.kernelFile = kernelPkgs.stdenv.hostPlatform.linux-kernel.target;

  # Start cooling earlier than the firmware's default curve.
  services.thinkfan = {
    enable = true;
    # Search by driver name: hwmon numbering changes across boots.
    sensors = map (name: {
      type = "hwmon";
      query = "/sys/class/hwmon";
      inherit name;
      indices = [ 1 ];
    }) [ "k10temp" "amdgpu" "acpitz" ];
    levels = [
      [ "level auto" 0 45 ]
      [ 2 40 55 ]
      [ 4 48 65 ]
      [ 6 58 75 ]
      [ 7 68 85 ]
      [ "level full-speed" 78 32767 ]
    ];
    extraArgs = [ "-s" "2" ];
  };

  # Each start must save firmware control as thinkfan's restoration state.
  # Also restore it if the daemon fails before it can clean up itself.
  systemd.services.thinkfan = {
    preStart = ''
      echo 'level auto' > /proc/acpi/ibm/fan
    '';
    postStop = ''
      echo 'level auto' > /proc/acpi/ibm/fan
    '';
  };

  networking.hostName = "gengar"; # Define your hostname.
  networking.nat.enable = true;
  networking.nat.internalInterfaces = ["ve-+"];
  networking.nat.externalInterface = "wlp1s0";
  networking.nat.enableIPv6 = true;

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  systemd.services.ModemManager = {
    aliases = [ "dbus-org.freedesktop.ModemManager1.service" ];
    wantedBy = [ "multi-user.target" "network.target" ];
    enable = true;
    path = [ pkgs.libqmi ];
  };

  networking.modemmanager.fccUnlockScripts = [
    {id = "1eac:1007"; path = "${fccUnlockScript}";}
  ];

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?
}

