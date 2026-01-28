{ config, pkgs, lib, ... }:

let
  legacyMounts = lib.optional (config.custom.cifsSharePath != "" && config.custom.cifsMountPoint != "") {
    sharePath = config.custom.cifsSharePath;
    mountPoint = config.custom.cifsMountPoint;
    extraOptions = [];
  };
  effectiveMounts = if (config.custom.cifsMounts != []) then config.custom.cifsMounts else legacyMounts;
  defaultOptions = [
    "nofail"
    "_netdev"
    "x-systemd.automount"
    "x-systemd.idle-timeout=60"
    "noatime"
    "rw"
    "credentials=${config.sops.secrets.cifs-creds.path}"
    "gid=smbusers"
    "file_mode=0770"
    "dir_mode=0770"
    "vers=3.0"
  ];
in
{
  options = {
    custom.cifsSharePath = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "SMB/CIFS share device path (e.g., //server/share). When set, /mnt/sfs will be mounted using these credentials.";
    };

    custom.cifsMountPoint = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Absolute mount point directory for the CIFS share (e.g., /mnt/sfs).";
    };

    custom.cifsMounts = lib.mkOption {
      type = lib.types.listOf (lib.types.submodule ({ lib, ... }: {
        options = {
          sharePath = lib.mkOption {
            type = lib.types.str;
            description = "SMB/CIFS share device path (e.g., //server/share).";
          };
          mountPoint = lib.mkOption {
            type = lib.types.str;
            description = "Absolute mount point directory for the CIFS share (e.g., /mnt/sfs).";
          };
          extraOptions = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [];
            description = "Additional mount options to append to the default CIFS options.";
          };
        };
      }));
      default = [];
      description = "List of CIFS mounts for this host.";
    };
  };

  config = {
    # System settings
    system.stateVersion = "25.05";
    
    # Boot settings
    boot = {
      loader.systemd-boot.enable = true;
      loader.systemd-boot.memtest86.enable = true;
      loader.efi.canTouchEfiVariables = true;
      loader.timeout = 2;
      #requires appimage-run to be installed, allows for appimage to be run directly
      binfmt.registrations.appimage = {
        wrapInterpreterInShell = false;
        interpreter = "${pkgs.appimage-run}/bin/appimage-run";
        recognitionType = "magic";
        offset = 0;
        mask = ''\xff\xff\xff\xff\x00\x00\x00\x00\xff\xff\xff'';
        magicOrExtension = ''\x7fELF....AI\x02'';
      };
    };
  
    # Networking
    networking = {
      networkmanager.enable = true;
      firewall = {
        enable = true;
        allowedTCPPorts = [ 22 ];
      };
    };
  
    # Time zone and locale
    time.timeZone = "America/New_York";
    i18n.defaultLocale = "en_US.UTF-8";
    
    # Console settings
    console = {
      font = "Lat2-Terminus16";
      keyMap = "us";
    };

    # Fonts
    fonts.packages = with pkgs; [
      cantarell-fonts
      corefonts
      dejavu_fonts
      google-fonts
      liberation_ttf
      noto-fonts
    ];
  
    # Sound
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true; # Provides PulseAudio compatibility
    };

    # SSH Enable
    services.openssh.enable = true;
  
    # Enable nix flakes
    nix = {
      package = pkgs.nixVersions.stable;
      extraOptions = ''
        experimental-features = nix-command flakes
      '';
      settings = {
        auto-optimise-store = true;
        trusted-users = [ "root" "@wheel" ];
      };
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
    };
  
    # Security
    security = {
      sudo.wheelNeedsPassword = true;
      rtkit.enable = true;
    };
  
    # sops-nix configuration
    sops = {
      age = {
        keyFile = "/root/.config/sops/age/keys.txt";
      };
  
      secrets = {
        cifs-creds = {
          sopsFile = ../../secrets/secrets.yaml;
          format = "yaml";
          key = "cifs-creds";
          owner = "root";
          group = "root";
          mode = "0400";
        };
        # User password hash - stored securely in SOPS
        user-password-hash = {
          sopsFile = ../../secrets/secrets.yaml;
          format = "yaml";
          key = "user-password-hash";
          owner = "root";
          group = "root";
          mode = "0400";
        };
      };
    };
  
    # Ensure smbusers group exists; members set in user modules
    users.groups.smbusers = {};
  
    # Build mounts list from either the list option or the legacy single options
    fileSystems = lib.mkIf (effectiveMounts != []) (lib.listToAttrs (map (m: {
      name = m.mountPoint;
      value = {
        device = m.sharePath;
        fsType = "cifs";
        options = defaultOptions ++ m.extraOptions;
      };
    }) effectiveMounts));
  
    systemd.tmpfiles.rules = lib.mkIf (effectiveMounts != []) (map (m: "d ${m.mountPoint} 0770 root smbusers -") effectiveMounts);

    # System-wide mime type associations
    environment.etc."xdg/mimeapps.list".text = ''
      [Default Applications]
      image/jpeg=com.interversehq.qView.desktop;
      image/png=com.interversehq.qView.desktop;
      image/gif=com.interversehq.qView.desktop;
      image/bmp=com.interversehq.qView.desktop;
      image/tiff=com.interversehq.qView.desktop;
      image/webp=com.interversehq.qView.desktop;
      image/avif=com.interversehq.qView.desktop;
      image/x-raw=com.interversehq.qView.desktop;
      application/pdf=qpdfview.desktop;
    '';
  };

} 