# Deployment Guide for MacBook A2337

## Overview

This NixOS configuration is now configured for:
- **MacBook A2337** (Apple Silicon - aarch64-linux)
- **GitHub deployment** support
- **Secure secrets management** with SOPS

## Pre-Deployment Checklist

### ✅ Security Fixes Applied
- [x] Hardcoded password hash removed (now uses SOPS)
- [x] Personal information removed/redacted
- [x] `.gitignore` created to protect secrets
- [x] SOPS configuration templates created
- [x] System architecture updated to `aarch64-linux`
- [x] Hardware configuration updated for Apple Silicon

### ⚠️ Required Setup Before Deployment

1. **Generate AGE Key Pair**
   ```bash
   age-keygen -o age-key.txt
   ```

2. **Configure SOPS**
   ```bash
   cp .sops.yaml.example .sops.yaml
   # Edit .sops.yaml and add your AGE public key
   ```

3. **Create Encrypted Secrets**
   ```bash
   cp secrets/secrets.yaml.example secrets/secrets.yaml
   # Edit secrets/secrets.yaml with your values
   sops -e -i secrets/secrets.yaml  # Encrypt the file
   ```

4. **Set Up Private Key on Host**
   ```bash
   sudo install -d -m 700 /root/.config/sops/age
   sudo cp age-key.txt /root/.config/sops/age/keys.txt
   sudo chmod 600 /root/.config/sops/age/keys.txt
   ```

## GitHub Deployment

### Option 1: Deploy from GitHub Repository

1. **Push to GitHub** (after completing security setup):
   ```bash
   git init
   git add .
   git commit -m "Initial NixOS configuration"
   git remote add origin https://github.com/username/repo.git
   git push -u origin main
   ```

2. **Deploy on MacBook**:
   ```bash
   sudo nixos-rebuild switch --flake github:username/repo#perone1
   ```

### Option 2: Deploy from Local Clone

1. **Clone repository**:
   ```bash
   git clone https://github.com/username/repo.git /etc/nixos
   cd /etc/nixos
   ```

2. **Deploy**:
   ```bash
   sudo nixos-rebuild switch --flake .#perone1
   ```

## Important Notes

### Apple Silicon Considerations

- **Graphics**: Apple Silicon graphics support in NixOS may be limited. The configuration uses generic `modesetting` driver.
- **Boot**: Ensure your MacBook is set up to boot NixOS (may require specific installation method).
- **Hardware**: Some Apple-specific hardware features may not be fully supported.

### Security Reminders

1. **Never commit**:
   - `secrets/secrets.yaml` (encrypted secrets)
   - `.sops.yaml` (contains public key, but keep private)
   - AGE private keys
   - Password hashes

2. **Always verify** `.gitignore` is working:
   ```bash
   git status  # Should not show secrets files
   ```

3. **Use private repositories** if possible for configuration files.

## Troubleshooting

### SOPS Decryption Errors
- Verify AGE private key is in `/root/.config/sops/age/keys.txt`
- Check key permissions: `sudo ls -la /root/.config/sops/age/keys.txt`
- Ensure key matches the public key in `.sops.yaml`

### Build Errors
- Check system architecture matches: `uname -m` should show `aarch64`
- Verify flake inputs are accessible: `nix flake show`

### Deployment Errors
- Ensure SSH access to host (if remote deployment)
- Check sudo permissions
- Verify network connectivity

## Next Steps

1. Customize user configuration in `users/punta1/`
2. Add your SSH public keys to `users/punta1/default.nix`
3. Configure additional packages in `pkgs/`
4. Adjust desktop environment settings as needed

