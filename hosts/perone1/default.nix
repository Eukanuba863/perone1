{ config, pkgs, lib, hostName, ... }:

{
  # MacBook A2337 (Apple Silicon) hardware configuration
  imports = [ ./hardware-configuration.nix ];

  boot = {
    # Apple Silicon kernel modules
    kernelModules = [
      "hid_sony"  # Keep if using PS3 controller
    ];
    kernelPackages = pkgs.linuxPackages_latest;
    kernelParams = [ 
      "bluetooth.disable_ertm=1"  # Keep if needed for Bluetooth stability
    ];
  };

  # Host-specific settings
  networking.hostName = hostName;

  # Hardware configuration for Apple Silicon
  hardware = {
    enableRedistributableFirmware = true;
    # Apple Silicon doesn't use x86 microcode updates
    
    # Graphics configuration for Apple Silicon
    # Note: Graphics acceleration on Apple Silicon in NixOS may be limited
    graphics = {
      enable = true;
      # Apple Silicon is 64-bit only, no 32-bit support needed
      extraPackages = with pkgs; [
        mesa 
        vulkan-loader
        vulkan-validation-layers
      ]; 
    };
  };

  # Enable virtualisation
  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
  virtualisation.docker.enable = true;

  #enable bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    package = pkgs.bluez;
    settings = {
      General = {
        Enable = (
          "Source," + 
          "Sink," +
          "Media," + 
          "Socket," +
          "Control," +
          "Gateway," +
          "ISO"
        );
        ControllerMode = "dual";
      };
    };
    #to make ps3 bluetooth work
    input = {
      General = {
        ClassicBondedOnly = false;
        UserspaceHID = false;
      };
    };
  };
  # PS3 controller support (if needed)
  services.udev = {
    extraRules = ''
      # DualShock 3 over USB
      KERNEL=="hidraw", ATTRS{idVendor}=="054c", ATTRS{idProduct}=="0268", MODE="0666"
      # DualShock 3 over Bluetooth
      SUBSYSTEM=="input", KERNEL=="hidraw*", KERNELS=="*054C:0268*", MODE="0666"
    '';
  };
  services.blueman.enable = true;

  # X11 video drivers for Apple Silicon
  # Note: Apple Silicon graphics support in NixOS may require additional configuration
  services.xserver.videoDrivers = [ "modesetting" ];  # Generic driver for Apple Silicon

  # System packages for Apple Silicon
  environment.systemPackages = with pkgs; [
    # Graphics packages
    mesa
    vulkan-tools
    vulkan-loader
    vulkan-validation-layers
    clinfo
    mesa-demos
    
    # Development tools - add your preferred development tools here
    # Example: vscode, jetbrains IDEs, language-specific tools
    
    # Media applications - add your preferred media applications here
    # Example: image editors, music players, video players
    
    # Office applications - add your preferred office tools here
    # Example: document editors, spreadsheet applications, presentation tools
  ];

  # Environment variables for Apple Silicon graphics
  # Note: These may need adjustment based on actual Apple Silicon graphics support
  environment.variables = {
    # Remove AMD-specific variables - Apple Silicon uses different graphics stack
  };

} 
