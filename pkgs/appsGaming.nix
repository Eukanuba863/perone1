{ config, pkgs, lib, unstable, ... }:

{
  imports = [];

  # Gaming-related packages
  environment.systemPackages = with pkgs; [
    rpcs3
    superTuxKart
    zeroad
    zeroad-data
  ];

  # Steam configuration
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
  };
} 