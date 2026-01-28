{ config, pkgs, lib, ... }:

# Application package modules for NixOS configuration
# These modules provide pre-defined sets of applications that can be
# selectively included in host configurations.

{
  imports = [
    ./appsCore.nix
    ./firefox.nix
  ];
} 