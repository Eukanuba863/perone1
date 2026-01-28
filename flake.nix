{
  description = "NixOS system configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    
    home-manager = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix.url = "github:Mic92/sops-nix";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, sops-nix, ... }@inputs:
    let
      # Helper function to create system-specific pkgs
      mkPkgs = system: import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      
      # Helper function to create unstable packages
      mkUnstablePkgs = system: import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # Helper function to create a NixOS configuration for a specific host
      mkHost = { system, hostName, users ? [], windowManager ? "x11", desktopEnvironment ? "xfce", 
                 withExtendedApps ? false, withGamingApps ? false, cifsMounts ? [] }: 
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { 
            inherit inputs system hostName windowManager desktopEnvironment;
            unstable = mkUnstablePkgs system;
          };
          modules = [
            # Host-specific configuration
            ./hosts/${hostName}
            # Host-specific desktop environment settings
            ({ hostName, desktopEnvironment, ... }: {
              imports = 
                if desktopEnvironment == "xfce" then [ ./hosts/${hostName}/de/xfce.nix ]
                else if desktopEnvironment == "gnome" then [ ./hosts/${hostName}/de/gnome.nix ]
                else [];
            })

            # Common items
            ./modules/system/common.nix
            ./modules/system/printing.nix
            ./modules/system/shellScripts/default.nix
            ./pkgs/default.nix
            
            # Window manager and desktop environment
            ./modules/system/wm/${windowManager}.nix
            ./modules/system/de/${desktopEnvironment}.nix

            # Application packages
            ({ config, lib, ... }: {
              imports = 
                (if withExtendedApps then [ ./pkgs/appsExtended.nix ] else []) ++
                (if withGamingApps then [ ./pkgs/appsGaming.nix ] else []);
            })

            # Per-host CIFS mounts
            ({ ... }: { custom.cifsMounts = cifsMounts; })

            # Package management - let NixOS handle packages properly
            {
              nixpkgs.pkgs = mkPkgs system;
            }

            # make users
          ] ++ (map (user: ./users/${user}/default.nix) users) ++ [

            sops-nix.nixosModules.sops

            # Home-manager configuration
            home-manager.nixosModules.home-manager {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup-${toString builtins.currentTime}";
              home-manager.extraSpecialArgs = {
                inherit inputs system hostName windowManager desktopEnvironment;
                unstable = mkUnstablePkgs system;
              };
              home-manager.users = nixpkgs.lib.genAttrs users (user: 
                { config, pkgs, lib, hostName, windowManager, desktopEnvironment, unstable, ... }: {
                  imports = [
                    ./users/${user}/home.nix
                  ];
                }
              );
            }
          ];
        };
    in {
      nixosConfigurations = {
        # MacBook A2337 (Apple Silicon) configuration
        # To deploy from GitHub: nixos-rebuild switch --flake github:username/repo#perone1
        # To deploy from local: nixos-rebuild switch --flake .#perone1
        perone1 = mkHost {
          system = "aarch64-linux";  # Apple Silicon (M1/M2)
          hostName = "perone1";
          users = [ "punta1" ];
          windowManager = "x11";
          desktopEnvironment = "xfce";
          withExtendedApps = true;
          withGamingApps = false;
          cifsMounts = [
            {
              sharePath = "";
              mountPoint = "";
            }
          ];
        };
        
      };
    };
} 