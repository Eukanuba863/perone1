{ config, pkgs, lib, ... }:

{
  # Create user account
  # SECURITY: Password hash is stored in SOPS secrets, not hardcoded here
  users.users.punta1 = {
    isNormalUser = true;
    description = "User Account";
    group = "users";
    extraGroups = [ 
      "wheel" 
      "networkmanager" 
      "libvirtd"
      "scanner"
      "smbusers"
      "video"
    ];
    # Password hash from SOPS secrets
    # Generate a hashed password with: mkpasswd -m sha-512
    # Store the hash in secrets/secrets.yaml under "user-password-hash"
    initialHashedPassword = builtins.readFile config.sops.secrets.user-password-hash.path;
    # For SSH key authentication
    openssh.authorizedKeys.keys = [
      # Add your SSH public key here in the format:
      # "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI... user@host"
      # Or store in SOPS secrets for better security
    ];
  };
} 