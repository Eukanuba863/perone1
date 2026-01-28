{ config, pkgs, lib, ... }:

{
  # Enable XWayland for compatibility
  services.xserver.enable = true;

  # Wayland related packages
  environment.systemPackages = with pkgs; [
    wl-clipboard
    wlr-randr
    grim
    slurp
  ];

  # Enable XDG portal for screen sharing
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
  };

  # Set environment variables for Wayland
  environment.sessionVariables = {
    MOZ_ENABLE_WAYLAND = "1";
    XDG_SESSION_TYPE = "wayland";
    _JAVA_AWT_WM_NONREPARENTING = "1";
  };
} 