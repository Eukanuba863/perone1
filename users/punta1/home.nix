{ config, pkgs, lib, hostName, windowManager, desktopEnvironment, unstable, ... }:

{
  # Import common home configuration
  imports = [
    ../../modules/home-manager/common.nix
  ] ++ (
    if desktopEnvironment == "xfce" then [ ./de/xfce.nix ]
    else if desktopEnvironment == "gnome" then [ ./de/gnome.nix ]
    else []
  );
  
  # User-specific home configuration
  home = {
    username = "punta1";
    homeDirectory = lib.mkDefault "/home/punta1";
    
    # User-specific packages
    packages = with pkgs; [
      # Development tools - add your preferred development tools here
      # Example: vscode, jetbrains IDEs, language-specific tools
      
      # Media applications - add your preferred media applications here
      # Example: image editors, music players, video players
      
      # Communication tools - add your preferred communication tools here
      # Example: messaging apps, email clients, video conferencing
      
      # Productivity tools - add your preferred productivity tools here
      # Example: note-taking apps, task managers, office suites
    ];
    
    # User-specific file associations
    file = {
      # Editor/IDE settings
      # ".config/Code/User/settings.json".text = ''
      #   {
      #     "editor.fontFamily": "Your preferred font",
      #     "editor.fontSize": 14,
      #     "workbench.colorTheme": "Your preferred theme"
      #   }
      # '';
      
      # Wallpaper - place your wallpaper in the wallpapers directory
      # ".local/share/wallpapers/default.jpg".source = ./wallpapers/default.jpg;
    };
  };
  
  # User-specific git configuration
  # SECURITY: Remove or replace with your actual information
  # Consider storing in SOPS secrets if you want to keep it private
  programs.git = {
    enable = true;
    # Uncomment and configure with your information:
    # settings = {
    #   user.name = "Your Name";
    #   user.email = "your.email@example.com";
    # };
  };
  
  # Window manager specific configurations
  programs.waybar.enable = windowManager == "wayland";
  
  # SSH configuration
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    matchBlocks = {
      # Default configuration for all hosts
      "*" = {
        forwardAgent = false;
        addKeysToAgent = "no";
        compression = false;
        serverAliveInterval = 0;
        serverAliveCountMax = 3;
        hashKnownHosts = false;
        userKnownHostsFile = "~/.ssh/known_hosts";
        controlMaster = "no";
        controlPath = "~/.ssh/master-%r@%n:%p";
        controlPersist = "no";
      };
      # Add your SSH hosts here
      # "example.com" = {
      #   identityFile = "~/.ssh/id_ed25519";
      # };
    };
  };
  
  # Enable services
  services = {
  };

} 