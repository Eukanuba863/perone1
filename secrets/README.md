# SOPS Secrets Management

## Security Notice
⚠️ **NEVER commit the actual `secrets.yaml` or `.sops.yaml` files to Git!**
- Use `.gitignore` to prevent accidental commits
- Only commit `.sops.yaml.example` and `secrets.yaml.example` as templates

## Initial Setup

### 1. Generate AGE Key Pair
```bash
# Generate a new AGE key pair
age-keygen -o age-key.txt

# This creates:
# - Public key (starts with age1...) - goes in .sops.yaml
# - Private key (starts with AGE-SECRET-KEY-1...) - goes on the host
```

### 2. Configure .sops.yaml
```bash
# Copy the example file
cp .sops.yaml.example .sops.yaml

# Edit .sops.yaml and replace the AGE public key with your own
# The public key starts with "age1..."
```

### 3. Create secrets.yaml
```bash
# Copy the example file
cp secrets/secrets.yaml.example secrets/secrets.yaml

# Edit secrets.yaml with your actual values
sops secrets/secrets.yaml

# Or manually edit, then encrypt:
sops -e -i secrets/secrets.yaml
```

### 4. Place Private Key on Host
On the NixOS host where secrets will be decrypted:

```bash
# Create directory structure
sudo install -d -m 700 /root/.config/sops/age

# Add your private AGE key (starts with AGE-SECRET-KEY-1...)
# Option 1: Copy from file
sudo cp /path/to/your/age-key.txt /root/.config/sops/age/keys.txt

# Option 2: Append key string directly
sudo bash -c 'echo "AGE-SECRET-KEY-1..." >> /root/.config/sops/age/keys.txt'

# Set proper permissions
sudo chmod 600 /root/.config/sops/age/keys.txt
sudo chown root:root /root/.config/sops/age/keys.txt
```

## Secrets Structure

The `secrets.yaml` file should contain:

- `cifs-creds`: CIFS/SMB mount credentials
- `user-password-hash`: SHA-512 hashed password for user account

Generate password hash:
```bash
mkpasswd -m sha-512
```

## Security Best Practices

1. **Never commit secrets** - Always use `.gitignore`
2. **Use separate keys per environment** - Different keys for dev/staging/prod
3. **Rotate keys regularly** - Change AGE keys periodically
4. **Limit key access** - Only root should have access to private keys
5. **Backup keys securely** - Store AGE private keys in a secure password manager