{ config, pkgs, lib, ... }:

{
  # Enable X11 windowing system
  services.xserver = {
    enable = true;
    
    # Configure keymap
    xkb.layout = "us";
    xkb.options = "eurosign:e";
    
    # Display manager
    displayManager = {
      lightdm.enable = true;
    };
    
  };

  services.displayManager.defaultSession = "xfce";

  # Enable touchpad support
  services.libinput.enable = true;

  # X11 related packages
  environment.systemPackages = with pkgs; [
    xorg.xkill
    xorg.xev
    #xorg.xrandr
    #arandr
    xclip
  ];
} 