{ config, pkgs, lib, ... }:

{
  # Enable XFCE desktop environment
  services.xserver.desktopManager.xfce = {
    enable = true;
    noDesktop = false;
    enableXfwm = true;
  };

  # XFCE related packages
  environment.systemPackages = with pkgs; [
    xfce.catfish
    xfce.xfce4-whiskermenu-plugin
    xfce.xfce4-pulseaudio-plugin
    xfce.xfce4-systemload-plugin
    xfce.xfce4-weather-plugin
    xfce.xfce4-clipman-plugin
    xfce.xfce4-cpugraph-plugin
    xfce.xfce4-sensors-plugin
    xfce.xfce4-screenshooter
    xfce.xfce4-terminal
    xfce.xfce4-screensaver
    papirus-icon-theme
  ];

  # Set default theme
  environment.sessionVariables = {
    GTK_THEME = "Adwaita-dark";
  };

  # XFCE configuration system
  programs.xfconf.enable = true;

  # Thunar file manager and plugins
  programs.thunar = {
    enable = true;
    plugins = with pkgs.xfce; [
      thunar-archive-plugin
      thunar-media-tags-plugin
      thunar-volman
    ];
  };

  # Related services
  services.gvfs = {
    enable = true;
    package = lib.mkForce pkgs.gnome.gvfs;
  };
  services.tumbler.enable = true;

  security.pam.services = {
    lightdm = {};
    xfce4-screensaver = {};
  };

} 