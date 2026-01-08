#!/bin/bash
# Test script to verify Temporal setup

set -e

echo "🔍 Testing Temporal CLI setup..."

# Ensure PATH includes ~/.local/bin
export PATH="$HOME/.local/bin:$PATH"

# Check if temporal exists
if command -v temporal >/dev/null 2>&1; then
    echo "✅ Temporal CLI found: $(temporal --version)"
else
    echo "❌ Temporal CLI not found"
    echo "📦 Installing Temporal CLI..."
    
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
    
    # Get latest version
    LATEST_VERSION=$(curl -s https://api.github.com/repos/temporalio/cli/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')
    
    if [ -z "$LATEST_VERSION" ]; then
        echo "⚠️  Could not fetch latest version, using v2.0.0"
        LATEST_VERSION="v2.0.0"
    fi
    
    echo "📦 Downloading Temporal CLI $LATEST_VERSION for $TEMPORAL_ARCH..."
    
    # Create temporary directory
    TMP_DIR=$(mktemp -d)
    cd "$TMP_DIR"
    
    # Download Temporal CLI
    DOWNLOAD_URL="https://github.com/temporalio/cli/releases/download/${LATEST_VERSION}/temporal_${LATEST_VERSION#v}_linux_${TEMPORAL_ARCH}.tar.gz"
    
    echo "🔗 URL: $DOWNLOAD_URL"
    curl -L -o temporal.tar.gz "$DOWNLOAD_URL" || {
        echo "❌ Failed to download Temporal CLI"
        exit 1
    }
    
    # Extract
    echo "📂 Extracting..."
    tar -xzf temporal.tar.gz
    
    # Install to ~/.local/bin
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
    
    # Verify installation
    export PATH="$HOME/.local/bin:$PATH"
    if temporal --version > /dev/null 2>&1; then
        echo "✅ Installation successful!"
        temporal --version
    else
        echo "⚠️  Installation completed but verification failed"
        exit 1
    fi
fi

echo ""
echo "🚀 Testing Temporal server startup..."
temporal server start-dev > /tmp/temporal-test.log 2>&1 &
SERVER_PID=$!
sleep 5

# Check if server is running
if lsof -i :7233 >/dev/null 2>&1 || ss -tlnp 2>/dev/null | grep -q 7233; then
    echo "✅ Temporal server is running on port 7233"
    echo "🛑 Stopping test server..."
    kill $SERVER_PID 2>/dev/null || true
    echo "✅ Setup complete! You can now run: mise investigate-one ZPW"
else
    echo "⚠️  Temporal server may not have started"
    echo "📋 Server logs:"
    tail -20 /tmp/temporal-test.log 2>&1 || true
    kill $SERVER_PID 2>/dev/null || true
    exit 1
fi

