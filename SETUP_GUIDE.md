# RepoSwarm Setup Guide for cybota_playwright

## 📚 Understanding RepoSwarm (Based on Video)

RepoSwarm is an AI-powered tool that:
- **Analyzes GitHub repositories** using Gemini AI
- **Generates `.arch.md` files** containing architecture documentation
- **Runs via Temporal workflows** (daily or on-demand)
- **Stores results** in a centralized "Architecture Hub" repository
- **Uses AI prompts** to extract:
  - Dependencies (package.json, requirements.txt, etc.)
  - Security issues (top 10 security concerns)
  - APIs and their schemas
  - Deployment methods (CI/CD)
  - Authentication/Authorization
  - Monitoring tools
  - Database schemas
  - And much more...

### Key Benefits:
1. **Always up-to-date**: Regenerates docs daily when repos have new commits
2. **AI-readable**: Markdown files that AI agents can easily query
3. **Centralized**: All repo docs in one place for cross-repo analysis
4. **Queryable**: Use Cursor/Gemini AI to ask questions across all repos

## 🚀 Installation Steps

### Step 1: Install Prerequisites

```bash
# Ensure mise is installed (tool version manager)
# If not installed:
curl https://mise.run | sh

# Install all required tools (Python, Temporal, uv)
cd /home/tjoa/Documents/serianu/repo-swarm
mise install
```

### Step 2: Set Up Environment Configuration

You have two options:

#### Option A: Use the Interactive Wizard (Recommended)
```bash
mise get-started
```

This will:
- Create `.env.local` file
- Prompt for your Google API key (for Gemini AI)
- Configure GitHub token (optional)
- Set up git user details

#### Option B: Manual Setup
```bash
# Copy the example file
cp env.example .env.local

# Edit .env.local and add your API key
# Required: GOOGLE_API_KEY=your-key-here (or GEMINI_API_KEY)
# DISABLED: ANTHROPIC_API_KEY=your-key-here  # Commented out in favor of GOOGLE_API_KEY
# Optional: GITHUB_TOKEN=your-token-here (for higher rate limits)
```

**Get your Google API key for Gemini:**
1. Go to https://makersuite.google.com/app/apikey or https://aistudio.google.com/app/apikey
# DISABLED: Claude API key instructions commented out
# **Get your Claude API key:**
# 1. Go to https://console.anthropic.com/
2. Create an account or sign in
3. Navigate to API Keys section
4. Create a new API key
5. Copy it to your `.env.local` file

**Get your GitHub token (optional but recommended):**
1. Go to https://github.com/settings/tokens
2. Generate new token (classic)
3. Select `repo` scope
4. Copy it to your `.env.local` file

### Step 3: Install Python Dependencies

```bash
mise dev-dependencies
```

This installs all required Python packages using `uv`.

### Step 4: Install Temporal CLI

**Important**: Temporal CLI is NOT available via mise. You need to install it manually.

#### Option A: Use the Installation Script (Recommended)

```bash
# Run the installation script
./install-temporal.sh

# Add to PATH if needed
export PATH="$HOME/.local/bin:$PATH"

# Verify installation
temporal --version
```

#### Option B: Manual Installation

For Fedora Linux:

```bash
# 1. Download the latest Temporal CLI
ARCH=$(uname -m)
if [ "$ARCH" = "x86_64" ]; then
    TEMPORAL_ARCH="amd64"
elif [ "$ARCH" = "aarch64" ]; then
    TEMPORAL_ARCH="arm64"
else
    echo "Unsupported architecture: $ARCH"
    exit 1
fi

# Get latest version
VERSION=$(curl -s https://api.github.com/repos/temporalio/cli/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/')

# Download and install
mkdir -p ~/.local/bin
cd /tmp
curl -L -o temporal.tar.gz "https://github.com/temporalio/cli/releases/download/${VERSION}/temporal_${VERSION#v}_linux_${TEMPORAL_ARCH}.tar.gz"
tar -xzf temporal.tar.gz
mv temporal ~/.local/bin/
chmod +x ~/.local/bin/temporal

# Add to PATH (add to ~/.bashrc for persistence)
export PATH="$HOME/.local/bin:$PATH"

# Verify
temporal --version
```

#### Option C: Using Docker (Alternative)

If you prefer not to install Temporal CLI directly, you can use Docker:

```bash
# Start Temporal server via Docker
docker run --rm -it -p 7233:7233 -p 8233:8233 temporalio/auto-setup:latest

# Then in another terminal, run your investigation
```

**Note**: After installing Temporal CLI, make sure it's in your PATH. The installation script installs it to `~/.local/bin`, which should be in your PATH by default on most Linux distributions.

## 📝 Adding Your cybota_playwright Repository

### Step 1: Add Repository to Configuration

Edit `prompts/repos.json` and add your repository. You'll need the GitHub URL.

**Example format:**
```json
{
  "repositories": {
    "cybota-playwright": {
      "url": "https://github.com/your-username/cybota_playwright",
      "description": "Playwright test automation framework",
      "type": "libraries"
    }
  }
}
```

**Repository Types:**
- `backend` - Backend services, APIs
- `frontend` - React, Vue, Angular apps
- `mobile` - React Native, Flutter apps
- `libraries` - NPM packages, Python packages, shared libraries
- `infra-as-code` - Terraform, CloudFormation, etc.
- `generic` - Default fallback

For `cybota_playwright`, use `libraries` or `generic` depending on what it contains.

### Step 2: Test Single Repository Investigation

Before analyzing all repos, test with just your repository:

```bash
# Test with your repository
mise investigate-one https://github.com/your-username/cybota_playwright

# Or if you added it to repos.json with name "cybota-playwright":
mise investigate-one cybota-playwright
```

This will:
1. Start Temporal server
2. Clone your repository
3. Analyze it using Gemini AI
4. Generate a `.arch.md` file in `temp/` directory

### Step 3: Analyze All Repositories

Once single repo works, analyze all configured repos:

```bash
mise investigate-all
```

**Options:**
```bash
# Force re-analysis (ignore cache)
mise investigate-all force

# Process multiple repos in parallel
mise investigate-all chunk-size 4

# Use a different Gemini model
mise investigate-all model gemini-1.5-flash
```

## 📂 Understanding the Output

After investigation, you'll find:

1. **`.arch.md` files** in `temp/` directory (local mode)
   - One file per repository
   - Contains all architecture information
   - Example: `temp/cybota-playwright.arch.md`

2. **Architecture Hub Repository** (if configured for production)
   - Centralized repo with all `.arch.md` files
   - Can be queried with AI tools like Cursor

## 🔍 Querying the Results

### Using Cursor (Recommended)

1. Open the `temp/` directory or your Architecture Hub repo in Cursor
2. Ask questions like:
   - "What monitoring tools are used across all repos?"
   - "Show me all security issues in cybota_playwright"
   - "What dependencies does cybota_playwright have?"
   - "Generate a report on all testing frameworks used"

### Using Custom Commands

The Architecture Hub includes Cursor commands (`.cursor/commands/`) for:
- Generating reports
- Cross-repo analysis
- Architecture decision records (ADRs)

## 🛠️ Troubleshooting

### Issue: Temporal server not found
```bash
# Reinstall Temporal via mise
mise install temporal

# Verify installation
mise which temporal
```

### Issue: ANTHROPIC_API_KEY not set
```bash
# Check if .env.local exists
ls -la .env.local

# If missing, run setup wizard
mise get-started

# Or manually create from example
cp env.example .env.local
# Then edit and add your API key
```

### Issue: Connection refused to Temporal
```bash
# Check if Temporal server is running
mise monitor-temporal

# Start Temporal server manually
mise dev-server

# Wait a few seconds, then try again
```

### Issue: Repository not found
- Verify the GitHub URL is correct
- Check if repository is private (needs GitHub token with repo access)
- Ensure repository exists and is accessible

## 📊 What Gets Analyzed

For each repository, RepoSwarm extracts:

### Shared Analysis (All Repos):
- High-level overview
- Dependencies (package.json, requirements.txt, etc.)
- Security check (top 10 issues)
- Authentication methods
- Authorization patterns
- Monitoring tools
- Deployment methods
- Core entities/models

### Type-Specific Analysis:
- **Backend**: APIs, databases, events, messaging
- **Frontend**: Components, state management, routing
- **Libraries**: API surface, internals
- **Mobile**: Device features, offline capabilities
- **Infrastructure**: Resources, environments

## 🎯 Next Steps

1. ✅ Set up `.env.local` with your API keys
2. ✅ Add `cybota_playwright` to `repos.json`
3. ✅ Test single repository investigation
4. ✅ Review generated `.arch.md` file
5. ✅ Set up Architecture Hub repository (optional, for production)
6. ✅ Configure daily runs (optional, via Temporal workflows)

## 📚 Additional Resources

- **Video**: https://www.youtube.com/watch?v=rOMf9xvpgtc
- **Sample Results Hub**: https://github.com/royosherove/repo-swarm-sample-results-hub
- **Prompts**: See `prompts/shared/` for analysis prompts
- **Documentation**: See `README.md` for more details

## 💡 Tips

1. **Start small**: Test with one repository first
2. **Use file storage**: For local testing, file storage is easier than DynamoDB
3. **Review prompts**: Customize prompts in `prompts/shared/` for your needs
4. **Cache wisely**: Use `force` flag only when needed (costs tokens)
5. **Monitor costs**: Each repo analysis costs ~$0.30-$1.00 depending on model

