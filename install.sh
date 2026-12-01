#!/usr/bin/env bash
set -euo pipefail

REPO="https://raw.githubusercontent.com/allwinvar/protonvpn-credentialless/main"
SCRIPT_NAME="protonvpn-credentialless.sh"   # adjust to your actual script filename
INSTALL_PATH="/usr/local/bin/protonvpn-free"

echo "Installing protonvpn-credentialless..."

# Download script
curl -fsSL "$REPO/$SCRIPT_NAME" -o "$INSTALL_PATH"

# Make executable
chmod 755 "$INSTALL_PATH"

# Add sudoers rule (passwordless for all users)
echo "ALL ALL=(root) NOPASSWD: $INSTALL_PATH" > /etc/sudoers.d/protonvpn-free
chmod 440 /etc/sudoers.d/protonvpn-free

echo ""
echo "✅ Installed! Run with:"
echo "   sudo protonvpn-free"   
