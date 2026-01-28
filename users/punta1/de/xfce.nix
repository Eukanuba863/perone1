{ config, pkgs, lib, ... }:

{
  # XFCE configuration via xfconf
  # Note: Some xfconf settings require an active XFCE session
  # These basic settings should work during activation
  xfconf.settings = {
    keyboards = {
      "Default/Numlock" = true;
    };
    thunar = {
      "default-view" = "ThunarDetailsView";
      "hidden-bookmarks" = [
        "computer:///"
        "recent:///"
      ];      
      "last-details-view-column-order" = "THUNAR_COLUMN_NAME,THUNAR_COLUMN_SIZE,THUNAR_COLUMN_SIZE_IN_BYTES,THUNAR_COLUMN_DATE_MODIFIED,THUNAR_COLUMN_PERMISSIONS,THUNAR_COLUMN_TYPE,THUNAR_COLUMN_LOCATION,THUNAR_COLUMN_GROUP,THUNAR_COLUMN_MIME_TYPE,THUNAR_COLUMN_DATE_CREATED,THUNAR_COLUMN_OWNER,THUNAR_COLUMN_DATE_ACCESSED,THUNAR_COLUMN_RECENCY,THUNAR_COLUMN_DATE_DELETED";
      "last-details-view-visible-columns" = "THUNAR_COLUMN_DATE_MODIFIED,THUNAR_COLUMN_NAME,THUNAR_COLUMN_PERMISSIONS,THUNAR_COLUMN_SIZE,THUNAR_COLUMN_TYPE";
      "last-details-view-zoom-level" = "THUNAR_ZOOM_LEVEL_25_PERCENT";
      "last-image-preview-visible" = true;
      "last-show-hidden" = true;
      "last-sort-column" = "THUNAR_COLUMN_NAME";
      "last-sort-order" = "GTK_SORT_ASCENDING";
      "misc-confirm-close-multiple-tabs" = false;
      "misc-date-style" = "THUNAR_DATE_STYLE_YYYYMMDD";
      "misc-thumbnail-mode" = "always";
      "misc-single-click" = false;
    };
    xfce4-desktop = {
      "backdrop/screen0/monitor0/workspace0/image-style" = 0;
      "backdrop/screen0/monitorDefault/workspace0/image-style" = 0; # 0 = None (solid color)
      "backdrop/screen0/monitorHDMI-0/workspace0/image-style" = 0;
      "backdrop/screen0/monitorDP-1/workspace0/image-style" = 0;
      "backdrop/screen0/monitoreDP-1/workspace0/image-style" = 0;
      "backdrop/screen0/monitorLVDS-1/workspace0/image-style" = 0;
      "backdrop/screen0/monitorVirtual-1/workspace0/image-style" = 0;
      "desktop-icons/file-icons/show-filesystem" = false;
      "desktop-icons/file-icons/show-home" = false;
      "desktop-icons/file-icons/show-trash" = false;
    };
    xfce4-panel = {
      "panels" = [ 1 ];
      "panels/panel-1/icon-size" = 16;
      "panels/panel-1/length" = 100;
      "panels/panel-1/plugin-ids" = [ 1 2 3 4 5 6 7 8 9 10 11 12 13 ];
      "panels/panel-1/position" = "p=6;x=0;y=0";
      "panels/panel-1/position-locked" = true;
      "panels/panel-1/size" = 26;
      "plugins/clipman/settings/max-images-in-history" = 0;
      "plugins/clipman/settings/save-on-quit" = true;
      "plugins/clipman/tweaks/max-menu-items" = 10;
      "plugins/clipman/tweaks/never-confirm-history-clear" = true;
      "plugins/plugin-1" = "applicationsmenu";
      "plugins/plugin-2" = "tasklist";
      "plugins/plugin-2/grouping" = 1;
      "plugins/plugin-3" = "separator";
      "plugins/plugin-3/expand" = true;
      "plugins/plugin-3/style" = 0;
      "plugins/plugin-4" = "cpugraph";
      "plugins/plugin-5" = "separator";
      "plugins/plugin-5/style" = 0;
      "plugins/plugin-6" = "xfce4-clipman-plugin";
      "plugins/plugin-7" = "power-manager-plugin";
      "plugins/plugin-8" = "systray";
      "plugins/plugin-9" = "pulseaudio";
      "plugins/plugin-9/enable-keyboard-shortcuts" = true;
      "plugins/plugin-10" = "separator";
      "plugins/plugin-10/style" = 0;
      "plugins/plugin-11" = "clock";
      "plugins/plugin-11/digital-time-format" = "%T";
      "plugins/plugin-12" = "separator";
      "plugins/plugin-12/style" = 0;
      "plugins/plugin-13" = "showdesktop";
    };
    xfwm4 = {
      "general/wrap_windows" = false;
    };
  };

  #NEEDED TO ENABLE GTK FIRST, check other configs!!!
  #need to ensure mounts are made as well, this should be dependent on xfce and mounts made
  gtk = {
    enable = true;
    gtk3 = {
      extraConfig = {
        gtk-recent-files-max-age = 0;
        gtk-recent-files-limit = 0;
        gtk-recent-files-enabled = 0;
      };
      bookmarks = [
      ];
    };
  };

  # Additional XFCE-related packages for the user
  # This includes Thunar plugins and other XFCE utilities
  home.packages = with pkgs.xfce; [
    # Thunar file manager plugins
    thunar-archive-plugin
    thunar-media-tags-plugin
    thunar-volman
    
    # XFCE panel plugins
    xfce4-whiskermenu-plugin
    xfce4-pulseaudio-plugin
    xfce4-systemload-plugin
    xfce4-weather-plugin
    xfce4-clipman-plugin
    xfce4-cpugraph-plugin
    xfce4-sensors-plugin
    xfce4-screenshooter
    xfce4-terminal
    xfce4-screensaver
  ];

  # Note: For session-dependent XFCE settings (like desktop background, panel layout),
  # you can either:
  # 1. Set them manually after logging in using xfconf-query
  # 2. Create a startup script that runs when the user logs in
  # 3. Use the system-level XFCE configuration in modules/system/de/xfce.nix
} 