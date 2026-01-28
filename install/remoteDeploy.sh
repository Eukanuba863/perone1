#!/usr/bin/env bash
# Remote NixOS deployment script
# Deploys NixOS configuration from local flake to a remote machine
# Always builds remotely and uses switch action
# Usage: ./remoteDeploy.sh [nixos-hostname] [ssh-target] [user] [flake-path]
#
# Arguments:
#   nixos-hostname: NixOS hostname for flake build (must be: perone1)
#   ssh-target:    SSH connection target (IP address or network hostname)
#   user:          SSH user (optional, defaults to current user)
#   flake-path:    Path to directory containing flake.nix (optional, defaults to current directory)
#
# Environment Variables:
#   SKIP_SSH_TEST:       Set to 'true' to skip SSH connection test
#   SKIP_SUDO_PASSWORD:  Set to 'true' if passwordless sudo is configured on remote host
#   SKIP_AGE_KEY_PROMPT: Set to 'true' to skip AGE key prompt (only if key already exists on remote)
#   AGE_PRIVATE_KEY:     Set to provide AGE private key directly (not recommended for security)
#
# AGE Key Support:
#   - Multiple AGE keys are supported in /root/.config/sops/age/keys.txt
#   - Each key should be on its own line
#   - SOPS will try all keys in the file to decrypt secrets
#   - The script will check if a key already exists before adding it
#   - If the key file exists, new keys will be appended (won't overwrite)

set -e

# Known NixOS hostnames (required for flake build)
KNOWN_NIXOS_HOSTS=("perone1")

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Parse arguments
NIXOS_HOSTNAME="${1:-}"
SSH_TARGET="${2:-}"
TARGET_USER="${3:-}"
FLAKE_PATH="${4:-}"

# Flags
SKIP_SSH_TEST="${SKIP_SSH_TEST:-false}"
SKIP_SUDO_PASSWORD="${SKIP_SUDO_PASSWORD:-false}"
SKIP_AGE_KEY_PROMPT="${SKIP_AGE_KEY_PROMPT:-false}"

# AGE key variables
AGE_PRIVATE_KEY="${AGE_PRIVATE_KEY:-}"
AGE_KEY_PATH="/root/.config/sops/age/keys.txt"
HARDWARE_CONFIG_REMOTE="/etc/nixos/hardware-configuration.nix"

# Cleanup function
cleanup() {
    unset AGE_PRIVATE_KEY
}
trap cleanup EXIT INT TERM

# Function to validate AGE private key format
validate_age_key() {
    local key="$1"
    # AGE private keys start with "AGE-SECRET-KEY-1" and are base64 encoded
    if [[ ! "$key" =~ ^AGE-SECRET-KEY-1[A-Z0-9]{58}$ ]]; then
        return 1
    fi
    return 0
}

# Function to prompt for AGE private key
prompt_age_key() {
    if [ "$SKIP_AGE_KEY_PROMPT" = "true" ]; then
        echo -e "${YELLOW}Skipping AGE key prompt (SKIP_AGE_KEY_PROMPT=true)${NC}"
        echo -e "${YELLOW}Assuming AGE key is already configured on remote host${NC}"
        return 0
    fi
    
    echo ""
    echo -e "${BLUE}=== SOPS AGE Key Setup ===${NC}"
    echo -e "${YELLOW}SOPS requires an AGE private key for decrypting secrets.yaml${NC}"
    echo ""
    echo -e "${BLUE}AGE Key Requirements:${NC}"
    echo "  - Must start with: AGE-SECRET-KEY-1"
    echo "  - Followed by 58 uppercase alphanumeric characters"
    echo "  - Total length: 74 characters"
    echo ""
    echo -e "${YELLOW}This key will be securely copied to: $AGE_KEY_PATH${NC}"
    echo -e "${YELLOW}on the remote host for SOPS decryption.${NC}"
    echo -e "${YELLOW}Note: Multiple keys are supported - if keys.txt already exists, the new key will be appended.${NC}"
    echo ""
    
    # Prompt for key with hidden input
    while true; do
        read -s -p "Enter AGE private key (input hidden): " AGE_PRIVATE_KEY
        echo ""
        
        if [ -z "$AGE_PRIVATE_KEY" ]; then
            echo -e "${RED}Error: AGE private key cannot be empty${NC}"
            echo ""
            continue
        fi
        
        # Validate key format
        if ! validate_age_key "$AGE_PRIVATE_KEY"; then
            echo -e "${RED}Error: Invalid AGE private key format${NC}"
            echo -e "${YELLOW}Key must start with 'AGE-SECRET-KEY-1' followed by 58 alphanumeric characters${NC}"
            echo ""
            continue
        fi
        
        # Confirm key entry
        read -s -p "Confirm AGE private key (input hidden): " AGE_CONFIRM
        echo ""
        
        if [ "$AGE_PRIVATE_KEY" != "$AGE_CONFIRM" ]; then
            echo -e "${RED}Error: Keys do not match. Please try again.${NC}"
            echo ""
            continue
        fi
        
        echo -e "${GREEN}✓ AGE private key validated${NC}"
        break
    done
}

# Function to check if AGE key file exists on remote
check_remote_age_key_file() {
    ssh "$TARGET_USER@$SSH_TARGET" "sudo test -f $AGE_KEY_PATH && sudo grep -q '^AGE-SECRET-KEY-1' $AGE_KEY_PATH" 2>/dev/null
}

# Function to check if specific AGE key already exists in remote file
check_specific_age_key_remote() {
    local key="$1"
    ssh "$TARGET_USER@$SSH_TARGET" "sudo test -f $AGE_KEY_PATH && sudo grep -Fxq '$key' $AGE_KEY_PATH" 2>/dev/null
}

# Function to setup AGE key on remote host
setup_age_key_remote() {
    if [ -z "$AGE_PRIVATE_KEY" ] && [ "$SKIP_AGE_KEY_PROMPT" = "true" ]; then
        if check_remote_age_key_file; then
            echo -e "${GREEN}✓ AGE key file already exists on remote host (SKIP_AGE_KEY_PROMPT=true)${NC}"
        else
            echo -e "${YELLOW}Skipping AGE key setup (no key provided and prompt skipped)${NC}"
        fi
        return 0
    fi
    
    if [ -z "$AGE_PRIVATE_KEY" ]; then
        prompt_age_key
    fi
    
    if [ -z "$AGE_PRIVATE_KEY" ]; then
        echo -e "${YELLOW}No AGE private key provided, skipping setup${NC}"
        return 0
    fi
    
    # Check if this specific key already exists
    if check_specific_age_key_remote "$AGE_PRIVATE_KEY"; then
        echo -e "${GREEN}✓ This AGE private key already exists in remote keys.txt${NC}"
        echo -e "${YELLOW}  Multiple keys are supported - SOPS will try all keys in the file${NC}"
        unset AGE_PRIVATE_KEY
        return 0
    fi
    
    echo ""
    echo -e "${BLUE}Setting up AGE private key on remote host...${NC}"
    
    # Create directory structure
    echo -e "${BLUE}Creating SOPS directory structure...${NC}"
    echo -e "${YELLOW}You may be prompted for sudo password on remote host${NC}"
    if ! ssh -t "$TARGET_USER@$SSH_TARGET" "sudo install -d -m 700 /root/.config/sops/age"; then
        echo -e "${RED}Error: Failed to create SOPS directory on remote host${NC}"
        echo -e "${YELLOW}This usually means:${NC}"
        echo -e "${YELLOW}  1. Sudo password was incorrect or cancelled${NC}"
        echo -e "${YELLOW}  2. User '$TARGET_USER' doesn't have sudo privileges${NC}"
        return 1
    fi
    
    # Check if keys.txt already exists
    KEY_FILE_EXISTS=false
    if check_remote_age_key_file; then
        KEY_FILE_EXISTS=true
        echo -e "${YELLOW}AGE keys.txt file already exists - appending new key (multiple keys supported)${NC}"
    else
        echo -e "${BLUE}Creating new AGE keys.txt file${NC}"
    fi
    
    # Write key to remote host - pass directly through SSH without temporary files
    echo -e "${BLUE}Writing AGE private key to remote host...${NC}"
    echo -e "${YELLOW}You may be prompted for sudo password again${NC}"
    
    # Pass key through SSH as environment variable to avoid stdin conflicts with sudo password prompt
    # Use sudo -E to preserve environment variables, allowing the key to be passed securely
    # Note: Environment variables may be visible in process lists, but this is necessary for sudo password prompt
    # The key is cleared from memory immediately after use
    # Use printf %q to properly escape the key for shell safety
    ESCAPED_KEY=$(printf '%q' "$AGE_PRIVATE_KEY")
    
    if [ "$KEY_FILE_EXISTS" = "true" ]; then
        # Append the new key to existing file
        # Use sudo -E to preserve AGE_KEY environment variable
        if ssh -t "$TARGET_USER@$SSH_TARGET" "export AGE_KEY=$ESCAPED_KEY && sudo -E bash -c 'echo \"\$AGE_KEY\" >> $AGE_KEY_PATH && chmod 600 $AGE_KEY_PATH && chown root:root $AGE_KEY_PATH'"; then
            echo -e "${GREEN}✓ AGE private key appended successfully${NC}"
            echo -e "${GREEN}  Location: $AGE_KEY_PATH${NC}"
            echo -e "${GREEN}  Note: Multiple keys are supported - SOPS will try all keys in the file${NC}"
        else
            echo -e "${RED}Error: Failed to append AGE private key${NC}"
            unset ESCAPED_KEY
            return 1
        fi
    else
        # Create new file with the key
        # Use sudo -E to preserve AGE_KEY environment variable
        if ssh -t "$TARGET_USER@$SSH_TARGET" "export AGE_KEY=$ESCAPED_KEY && sudo -E bash -c 'echo \"\$AGE_KEY\" > $AGE_KEY_PATH && chmod 600 $AGE_KEY_PATH && chown root:root $AGE_KEY_PATH'"; then
            echo -e "${GREEN}✓ AGE private key installed successfully${NC}"
            echo -e "${GREEN}  Location: $AGE_KEY_PATH${NC}"
            echo -e "${GREEN}  Permissions: 600 (root only)${NC}"
        else
            echo -e "${RED}Error: Failed to create AGE private key file${NC}"
            unset ESCAPED_KEY
            return 1
        fi
    fi
    
    # Clear escaped key from memory
    unset ESCAPED_KEY
    
    # Clear key from memory
    unset AGE_PRIVATE_KEY
}

# Function to prompt for NixOS hostname
prompt_nixos_hostname() {
    echo -e "${BLUE}Available NixOS hostnames: ${KNOWN_NIXOS_HOSTS[*]}${NC}"
    echo -e "${YELLOW}Note: This must match a hostname defined in your flake.nix${NC}"
    read -p "Enter NixOS hostname: " NIXOS_HOSTNAME
    NIXOS_HOSTNAME="${NIXOS_HOSTNAME:-}"
    
    if [ -z "$NIXOS_HOSTNAME" ]; then
        echo -e "${RED}Error: NixOS hostname is required${NC}"
        exit 1
    fi
    
    if [[ ! " ${KNOWN_NIXOS_HOSTS[@]} " =~ " ${NIXOS_HOSTNAME} " ]]; then
        echo -e "${RED}Error: '$NIXOS_HOSTNAME' is not a known NixOS hostname${NC}"
        echo -e "${YELLOW}Known hostnames: ${KNOWN_NIXOS_HOSTS[*]}${NC}"
        exit 1
    fi
}

# Function to prompt for SSH target
prompt_ssh_target() {
    echo -e "${BLUE}SSH target can be an IP address or network hostname${NC}"
    echo -e "${YELLOW}Examples: 192.168.1.100, host.local${NC}"
    read -p "Enter SSH target: " SSH_TARGET
    SSH_TARGET="${SSH_TARGET:-}"
    
    if [ -z "$SSH_TARGET" ]; then
        echo -e "${RED}Error: SSH target is required${NC}"
        exit 1
    fi
}

# Function to prompt for user
prompt_user() {
    DEFAULT_USER=$(whoami)
    read -p "Enter SSH user for $SSH_TARGET (default: $DEFAULT_USER): " TARGET_USER
    TARGET_USER="${TARGET_USER:-$DEFAULT_USER}"
}

# Function to prompt for flake path
prompt_flake_path() {
    # Try to find flake.nix in current directory or parent
    DEFAULT_PATH=""
    if [ -f "./flake.nix" ]; then
        DEFAULT_PATH="$(pwd)"
    elif [ -f "../flake.nix" ]; then
        DEFAULT_PATH="$(cd .. && pwd)"
    else
        DEFAULT_PATH="$(pwd)"
    fi
    
    echo -e "${BLUE}Enter the path to the directory containing flake.nix${NC}"
    echo -e "${YELLOW}Example: /mnt/sfs/documents/systemBackupFiles/NixOS${NC}"
    read -p "Enter flake path (default: $DEFAULT_PATH): " FLAKE_PATH
    FLAKE_PATH="${FLAKE_PATH:-$DEFAULT_PATH}"
    
    FLAKE_PATH="${FLAKE_PATH/#\~/$HOME}"
}

# Function to validate NixOS hostname
validate_nixos_hostname() {
    if [ -z "$NIXOS_HOSTNAME" ]; then
        echo -e "${RED}Error: NixOS hostname is required${NC}"
        exit 1
    fi
    
    if [[ ! " ${KNOWN_NIXOS_HOSTS[@]} " =~ " ${NIXOS_HOSTNAME} " ]]; then
        echo -e "${RED}Error: '$NIXOS_HOSTNAME' is not a known NixOS hostname${NC}"
        echo -e "${YELLOW}Known hostnames: ${KNOWN_NIXOS_HOSTS[*]}${NC}"
        exit 1
    fi
}

# Function to validate flake path
validate_flake_path() {
    if [ -z "$FLAKE_PATH" ]; then
        echo -e "${RED}Error: Flake path is required${NC}"
        exit 1
    fi
    
    FLAKE_PATH="${FLAKE_PATH/#\~/$HOME}"
    
    if [[ ! "$FLAKE_PATH" =~ ^/ ]]; then
        PARENT_DIR="$(dirname "$FLAKE_PATH")"
        if [ -d "$PARENT_DIR" ]; then
            FLAKE_PATH="$(cd "$PARENT_DIR" && pwd)/$(basename "$FLAKE_PATH")"
        fi
    fi
    
    if [ ! -d "$FLAKE_PATH" ]; then
        echo -e "${RED}Error: Flake path $FLAKE_PATH does not exist${NC}"
        exit 1
    fi
    
    if [ ! -f "$FLAKE_PATH/flake.nix" ]; then
        echo -e "${RED}Error: flake.nix not found at $FLAKE_PATH${NC}"
        echo -e "${YELLOW}Please ensure the path points to a directory containing flake.nix${NC}"
        exit 1
    fi
}

# Function to sync hardware-configuration.nix from remote host
sync_hardware_config() {
    HARDWARE_CONFIG_LOCAL="$FLAKE_PATH/hosts/$NIXOS_HOSTNAME/hardware-configuration.nix"
    
    echo -e "${BLUE}Syncing hardware-configuration.nix from remote host ($SSH_TARGET)...${NC}"
    echo -e "${YELLOW}  Source (remote): $HARDWARE_CONFIG_REMOTE${NC}"
    echo -e "${YELLOW}  Destination (flake): $HARDWARE_CONFIG_LOCAL${NC}"
    
    if ! ssh "$TARGET_USER@$SSH_TARGET" "test -f $HARDWARE_CONFIG_REMOTE" 2>/dev/null; then
        echo -e "${RED}Error: $HARDWARE_CONFIG_REMOTE not found on remote host${NC}"
        echo -e "${YELLOW}The remote machine must have hardware-configuration.nix at $HARDWARE_CONFIG_REMOTE${NC}"
        exit 1
    fi
    
    if [ -f "$HARDWARE_CONFIG_LOCAL" ]; then
        BACKUP_FILE="${HARDWARE_CONFIG_LOCAL}.backup.$(date +%Y%m%d_%H%M%S)"
        cp "$HARDWARE_CONFIG_LOCAL" "$BACKUP_FILE"
        echo -e "${GREEN}Backed up existing local hardware-configuration.nix to $(basename "$BACKUP_FILE")${NC}"
    fi
    
    mkdir -p "$(dirname "$HARDWARE_CONFIG_LOCAL")"
    
    ABSOLUTE_LOCAL_PATH="$(cd "$(dirname "$HARDWARE_CONFIG_LOCAL")" && pwd)/$(basename "$HARDWARE_CONFIG_LOCAL")"
    
    if scp "$TARGET_USER@$SSH_TARGET:$HARDWARE_CONFIG_REMOTE" "$ABSOLUTE_LOCAL_PATH" 2>/dev/null; then
        if [ -f "$ABSOLUTE_LOCAL_PATH" ]; then
            echo -e "${GREEN}✓ Successfully synced hardware-configuration.nix from remote host${NC}"
            echo -e "${GREEN}  File is now at: $ABSOLUTE_LOCAL_PATH${NC}"
        else
            echo -e "${RED}Error: File copy appeared to succeed but file not found at destination${NC}"
            if [ -f "$BACKUP_FILE" ]; then
                mv "$BACKUP_FILE" "$ABSOLUTE_LOCAL_PATH"
            fi
            exit 1
        fi
    else
        echo -e "${RED}Error: Failed to sync hardware-configuration.nix from remote host${NC}"
        exit 1
    fi
}

# Prompt for NixOS hostname if not provided
if [ -z "$NIXOS_HOSTNAME" ]; then
    prompt_nixos_hostname
else
    validate_nixos_hostname
fi

# Prompt for SSH target if not provided
if [ -z "$SSH_TARGET" ]; then
    prompt_ssh_target
fi

# Prompt for user if not provided
if [ -z "$TARGET_USER" ]; then
    prompt_user
fi

# Prompt for flake path if not provided
if [ -z "$FLAKE_PATH" ]; then
    echo ""
    prompt_flake_path
fi

# Validate flake path
validate_flake_path

# Display configuration summary
echo ""
echo -e "${GREEN}=== Deployment Configuration ===${NC}"
echo -e "NixOS hostname:  ${YELLOW}$NIXOS_HOSTNAME${NC} (for flake build)"
echo -e "SSH target:      ${YELLOW}$SSH_TARGET${NC} (for SSH connection)"
echo -e "SSH user:        ${YELLOW}$TARGET_USER${NC}"
echo -e "Flake path:      ${YELLOW}$FLAKE_PATH${NC}"
echo -e "Build mode:      ${YELLOW}build-remote${NC} (always)"
echo -e "Action:          ${YELLOW}switch${NC} (always)"
echo ""

# Test SSH connection
if [ "$SKIP_SSH_TEST" != "true" ]; then
    echo -e "${BLUE}Testing SSH connection to $TARGET_USER@$SSH_TARGET...${NC}"
    if ! ssh -o ConnectTimeout=5 -o BatchMode=yes "$TARGET_USER@$SSH_TARGET" exit 2>/dev/null; then
        echo -e "${YELLOW}Warning: Cannot connect without password prompt${NC}"
        echo ""
        echo "SSH key authentication is not set up for $TARGET_USER@$SSH_TARGET"
        echo ""
        read -p "Would you like to set up SSH key authentication now? (Y/n): " SETUP_SSH
        SETUP_SSH="${SETUP_SSH:-y}"
        
        if [ "${SETUP_SSH,,}" = "y" ]; then
            echo ""
            echo -e "${BLUE}Setting up SSH key authentication...${NC}"
            
            # Check if local SSH key exists
            if [ ! -f "$HOME/.ssh/id_rsa.pub" ] && [ ! -f "$HOME/.ssh/id_ed25519.pub" ]; then
                echo -e "${YELLOW}No SSH key found. Generating new ED25519 key...${NC}"
                ssh-keygen -t ed25519 -C "$(whoami)@$(hostname)" -f "$HOME/.ssh/id_ed25519" -N ""
                echo -e "${GREEN}✓ SSH key generated${NC}"
            fi
            
            # Copy SSH key to remote host
            echo -e "${BLUE}Copying SSH key to $TARGET_USER@$SSH_TARGET...${NC}"
            echo -e "${YELLOW}You will be prompted for the password on the remote host${NC}"
            
            if ssh-copy-id "$TARGET_USER@$SSH_TARGET"; then
                echo -e "${GREEN}✓ SSH key authentication set up successfully${NC}"
                echo ""
                
                # Test connection again
                if ssh -o ConnectTimeout=5 -o BatchMode=yes "$TARGET_USER@$SSH_TARGET" exit 2>/dev/null; then
                    echo -e "${GREEN}✓ SSH connection test successful${NC}"
                else
                    echo -e "${YELLOW}Warning: SSH key setup appeared successful but connection still requires password${NC}"
                    echo -e "${YELLOW}This might be due to SSH daemon configuration on the remote host.${NC}"
                    echo ""
                    read -p "Continue anyway? (y/N): " CONTINUE
                    if [ "${CONTINUE,,}" != "y" ]; then
                        exit 1
                    fi
                fi
            else
                echo -e "${RED}Failed to set up SSH key authentication${NC}"
                read -p "Continue anyway? (y/N): " CONTINUE
                if [ "${CONTINUE,,}" != "y" ]; then
                    exit 1
                fi
            fi
            echo ""
        else
            echo ""
            echo "You can set it up manually later with:"
            echo "  ssh-copy-id $TARGET_USER@$SSH_TARGET"
            echo ""
            read -p "Continue without SSH key authentication? (y/N): " CONTINUE
            if [ "${CONTINUE,,}" != "y" ]; then
                exit 1
            fi
            echo ""
        fi
    else
        echo -e "${GREEN}SSH connection successful${NC}"
        echo ""
    fi
fi

# Setup AGE key on remote host
setup_age_key_remote

# Sync hardware-configuration.nix from remote host before building
echo ""
sync_hardware_config
echo ""

# Build the command - always use build-remote and switch
# Use sudo like deploy.sh - root can access git repositories even if user doesn't own them
# This matches deploy.sh behavior and avoids git repository ownership issues
CMD="sudo nixos-rebuild switch --impure --no-write-lock-file --flake $FLAKE_PATH#$NIXOS_HOSTNAME"
CMD="$CMD --target-host $TARGET_USER@$SSH_TARGET"
CMD="$CMD --build-host  $TARGET_USER@$SSH_TARGET"

if [ "$TARGET_USER" != "root" ]; then
    CMD="$CMD --sudo"
    if [ "$SKIP_SUDO_PASSWORD" != "true" ]; then
        CMD="$CMD --ask-sudo-password"
    fi
fi

echo -e "${YELLOW}Building and activating on remote host: $SSH_TARGET${NC}"
echo -e "${YELLOW}Using NixOS configuration for: $NIXOS_HOSTNAME${NC}"
echo -e "${YELLOW}Using hardware-configuration.nix from: $HARDWARE_CONFIG_REMOTE${NC}"
echo ""
echo -e "${GREEN}Running deployment command...${NC}"
echo -e "${BLUE}$CMD${NC}"
echo ""

# Execute the command
cd "$FLAKE_PATH"
set +e
TEMP_ERROR_FILE=$(mktemp)
eval "$CMD" 2>&1 | tee "$TEMP_ERROR_FILE"
EXIT_CODE=${PIPESTATUS[0]}
ERROR_OUTPUT=$(cat "$TEMP_ERROR_FILE")
rm -f "$TEMP_ERROR_FILE"
set -e

if [ $EXIT_CODE -eq 0 ]; then
    echo ""
    echo -e "${GREEN}✓ Deployment successful!${NC}"
    echo -e "${GREEN}The new configuration is now active on $SSH_TARGET${NC}"
else
    echo ""
    echo -e "${RED}✗ Deployment failed with exit code $EXIT_CODE${NC}"
    echo ""
    echo -e "${YELLOW}Troubleshooting steps:${NC}"
    echo ""
    
    # Check for SOPS/AGE errors
    if echo "$ERROR_OUTPUT" | grep -qi "sops\|age\|decrypt"; then
        echo ""
        echo -e "${RED}SOPS/AGE decryption error detected${NC}"
        echo "  Possible causes:"
        echo "  1. AGE private key not installed correctly on remote host"
        echo "  2. Wrong AGE private key provided (doesn't match public key in .sops.yaml)"
        echo "  3. AGE key file permissions incorrect on remote host"
        echo ""
        echo "  Verification steps:"
        echo "  A) Check if AGE key exists on remote:"
        echo "     ssh $TARGET_USER@$SSH_TARGET 'sudo test -f $AGE_KEY_PATH && echo \"Key exists\" || echo \"Key missing\"'"
        echo ""
        echo "  B) Verify AGE key file permissions:"
        echo "     ssh $TARGET_USER@$SSH_TARGET 'sudo ls -la $AGE_KEY_PATH'"
        echo ""
    fi
    
    # Check for common error patterns
    if [ $EXIT_CODE -eq 255 ]; then
        echo -e "${RED}SSH connection error (exit code 255)${NC}"
        echo "  - Check SSH connectivity: ssh $TARGET_USER@$SSH_TARGET"
        echo "  - Verify the remote host is accessible"
        echo ""
    fi
    
    echo "General troubleshooting:"
    echo ""
    echo "1. Check systemd status on remote host:"
    echo "   ssh $TARGET_USER@$SSH_TARGET 'systemctl status local-fs.target boot.mount'"
    echo ""
    echo "2. Check systemd journal for errors:"
    echo "   ssh $TARGET_USER@$SSH_TARGET 'journalctl -xe --no-pager | tail -50'"
    echo ""
    echo "3. Verify the configuration builds correctly:"
    echo "   ssh $TARGET_USER@$SSH_TARGET 'sudo nixos-rebuild dry-build --flake $FLAKE_PATH#$NIXOS_HOSTNAME'"
    echo ""
    
    exit $EXIT_CODE
fi

