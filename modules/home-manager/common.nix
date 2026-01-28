{ config, pkgs, lib, ... }:

{
  # Home Manager configuration
  home = {
    # Basic settings
    stateVersion = "25.05";
  };
  
  # Git configuration
  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      init.defaultBranch = "main";
      pull.rebase = false;
    };
  };
  
  # Shell configuration
  programs.bash = {
    enable = true;
    shellAliases = {
      ll = "ls -la";
      update = "sudo nixos-rebuild switch --impure --flake .#$(hostname) 2>&1 | sudo tee errorLog.txt";
      upgrade = "sudo nix flake update && sudo nixos-rebuild switch --impure --flake .#$(hostname) 2>&1 | sudo tee errorLog.txt";
    };
    initExtra = ''
      # Add custom bash configuration here
      shopt -s histappend
      export HISTCONTROL=ignoredups:erasedups
      PROMPT_COMMAND="''${PROMPT_COMMAND:+$PROMPT_COMMAND; }history -a; history -n"
      export EDITOR=vim
      export PATH=$HOME/.local/bin:$PATH
    '';
  };
  
  # Vim configuration
  programs.vim = {
    enable = true;
    #defaultEditor = true;
    settings = {
      number = true;
      relativenumber = true;
      expandtab = true;
      tabstop = 2;
      shiftwidth = 2;
    };
  };
  
  # Direnv for project-specific environment variables
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

} 