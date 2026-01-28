{ config, pkgs, lib, ... }:

{
  imports = [];

  # Extended application packages
  environment.systemPackages = with pkgs; [
    digikam
    exiftool
    gimp
    handbrake
    kdePackages.kdenlive
    librecad
    freecad
  ];
} 