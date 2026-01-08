#!/bin/bash
# Install Temporal CLI for Fedora Linux
# This script downloads and installs the Temporal CLI binary

set -e

echo "🔧 Installing Temporal CLI for Fedora Linux..."

# Detect architecture
ARCH=$(uname -m)
case $ARCH in
    x86_64)
        TEMPORAL_ARCH="amd64"
        ;;
    aarch64|arm64)
        TEMPORAL_ARCH="arm64"
        ;;
    *)
        echo "❌ Unsupported architecture: $ARCH"
        exit 1
        ;;
esac

echo "📦 Downloading latest Temporal CLI for $TEMPORAL_ARCH..."

# Create temporary directory
TMP_DIR=$(mktemp -d)
cd "$TMP_DIR"

# Use the official Temporal download URL (simpler and more reliable)
DOWNLOAD_URL="https://temporal.download/cli/archive/latest?platform=linux&arch=${TEMPORAL_ARCH}"

echo "🔗 URL: $DOWNLOAD_URL"
echo "📥 Downloading..."

# Download with better error handling
HTTP_CODE=$(curl -L -w "%{http_code}" -o temporal.tar.gz "$DOWNLOAD_URL" 2>&1 | tail -1)

# Check if download was successful
if [ "$HTTP_CODE" != "200" ]; then
    echo "❌ Failed to download Temporal CLI (HTTP $HTTP_CODE)"
    echo "📋 Response preview:"
    head -20 temporal.tar.gz 2>&1 || true
    rm -f temporal.tar.gz
    exit 1
fi

# Verify it's actually a gzip file
if ! file temporal.tar.gz 2>/dev/null | grep -q "gzip\|compressed"; then
    echo "❌ Downloaded file is not a gzip archive"
    echo "📋 File type: $(file temporal.tar.gz 2>&1)"
    echo "📋 First 200 bytes:"
    head -c 200 temporal.tar.gz 2>&1 || true
    echo ""
    rm -f temporal.tar.gz
    exit 1
fi

# Extract
echo "📂 Extracting..."
tar -xzf temporal.tar.gz || {
    echo "❌ Failed to extract archive"
    echo "📋 Archive info:"
    file temporal.tar.gz 2>&1 || true
    rm -f temporal.tar.gz
    exit 1
}

# Install to /usr/local/bin (requires sudo) or ~/.local/bin
INSTALL_DIR="$HOME/.local/bin"
mkdir -p "$INSTALL_DIR"

# Move binary
if [ -f "temporal" ]; then
    cp temporal "$INSTALL_DIR/temporal"
    chmod +x "$INSTALL_DIR/temporal"
    echo "✅ Temporal CLI installed to $INSTALL_DIR/temporal"
else
    echo "❌ Binary not found in archive"
    exit 1
fi

# Cleanup
cd - > /dev/null
rm -rf "$TMP_DIR"

# Add to PATH if not already there
if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
    echo ""
    echo "⚠️  $INSTALL_DIR is not in your PATH"
    echo "Add this to your ~/.bashrc or ~/.zshrc:"
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
    echo ""
    echo "Or run this command now:"
    echo "  export PATH=\"\$HOME/.local/bin:\$PATH\""
fi

# Verify installation
if "$INSTALL_DIR/temporal" --version > /dev/null 2>&1; then
    echo "✅ Installation successful!"
    "$INSTALL_DIR/temporal" --version
else
    echo "⚠️  Installation completed but verification failed"
    echo "Try running: $INSTALL_DIR/temporal --version"
fi

