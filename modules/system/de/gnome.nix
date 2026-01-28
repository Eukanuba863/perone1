{ config, pkgs, lib, ... }:

{
  # Enable GNOME desktop environment
  services.xserver.desktopManager.gnome.enable = true;
  
  # Enable GDM display manager with Wayland support
  services.xserver.displayManager.gdm = {
    enable = true;
    wayland = true;
  };

  # GNOME related packages
  environment.systemPackages = with pkgs; [
    gnome-tweaks
    dconf-editor
    gnome-shell-extensions
    gnome-extension-manager
    adw-gtk3
    # Cursor themes
    adwaita-icon-theme
    # Wayland-specific packages
    firefox-wayland
    chromium
  ];

  # Enable common GNOME services
  services.gnome = {
    gnome-keyring.enable = true;
    gnome-online-accounts.enable = true;
    tinysparql.enable = true;
    localsearch.enable = true;
  };

  # Disable power-profiles-daemon to avoid conflict with tlp
  services.power-profiles-daemon.enable = false;

  # Exclude some default GNOME applications
  environment.gnome.excludePackages = with pkgs; [
    epiphany
    geary
    gnome-maps
    gnome-weather
    totem
  ];

  # Wayland-specific environment variables
  environment.sessionVariables = {
    MOZ_ENABLE_WAYLAND = "1";
    GDK_BACKEND = "wayland,x11";
    QT_QPA_PLATFORM = "wayland;xcb";
    _JAVA_AWT_WM_NONREPARENTING = "1";
  };

  # GNOME settings via dconf
  programs.dconf.enable = true;
  

} 