{ config, pkgs, lib, ... }:

{
  dconf.settings = {
    "org/gnome/nautilus/preferences" = {
      show-hidden-files = true;
      default-folder-viewer = "list-view"; # list-view|icon-view
      confirm-trash = false;
    };

    "org/gnome/desktop/background" = {
      picture-uri = "";
      picture-uri-dark = "";
      primary-color = "#000000";
      color-shading-type = "solid";
    };

    "org/gnome/desktop/interface" = {
      cursor-theme = lib.mkDefault "Adwaita";
      cursor-size = lib.mkDefault 24;
      color-scheme = lib.mkDefault "prefer-dark";
      enable-hot-corners = false;
      clock-show-date = true;
    };

    "org/gnome/settings-daemon/plugins/color" = {
      night-light-enabled = lib.mkDefault false;
    };

    # Terminal keybinding
    "org/gnome/settings-daemon/plugins/media-keys" = {
      custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
      ];
    };
    "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
      binding = "<Primary><Alt>t";
      command = "kgx";
      name = "Open Terminal";
    };

  };
} 