#!/bin/bash

# Script to run single repository investigation locally for testing
# Usage: ./single.sh [REPO_NAME_OR_URL] [force] [model MODEL] [max-tokens NUM] [type TYPE]
# Default repository is "is-odd" if not specified

# Always load .env.local file for local testing
if [ -f ".env.local" ]; then
    echo "📂 Loading configuration from .env.local..."
    set -a  # Export all variables
    source .env.local
    set +a  # Stop exporting
    echo "✅ Loaded .env.local"
else
    echo "⚠️  Warning: .env.local not found, using default local settings"
    # Set default environment variables for local testing
    export PROMPT_CONTEXT_STORAGE=file
    export SKIP_DYNAMODB_CHECK=true
    export LOCAL_TESTING=true
fi

echo "Setting up Single Repository Investigation (Local Mode)..."
echo "📝 Environment configured for local testing:"
echo "   PROMPT_CONTEXT_STORAGE=${PROMPT_CONTEXT_STORAGE:-file}"
echo "   SKIP_DYNAMODB_CHECK=${SKIP_DYNAMODB_CHECK:-true}"
echo "   LOCAL_TESTING=${LOCAL_TESTING:-true}"
echo ""

uv sync

# Ensure Temporal CLI is in PATH
export PATH="$HOME/.local/bin:$PATH"

# Check if Temporal is available
if ! command -v temporal >/dev/null 2>&1; then
    echo "❌ Error: Temporal CLI not found in PATH"
    echo "Installing Temporal CLI..."
    bash install-temporal.sh
    export PATH="$HOME/.local/bin:$PATH"
    
    # Verify installation
    if ! command -v temporal >/dev/null 2>&1; then
        echo "❌ Failed to install Temporal CLI"
        echo "Please install it manually: bash install-temporal.sh"
        exit 1
    fi
fi

# Start Temporal server in background
echo "Starting Temporal server..."
temporal server start-dev > /tmp/temporal-server.log 2>&1 &
SERVER_PID=$!
sleep 5

# Verify Temporal server is running
if ! lsof -i :7233 >/dev/null 2>&1 && ! ss -tlnp 2>/dev/null | grep -q 7233; then
    echo "⚠️  Warning: Temporal server may not have started properly"
    echo "Checking logs..."
    tail -20 /tmp/temporal-server.log 2>&1 || true
    echo "Waiting a bit longer..."
    sleep 3
fi

# Check if API key is set
# DISABLED: ANTHROPIC_API_KEY check commented out in favor of GOOGLE_API_KEY
# if [ -z "$ANTHROPIC_API_KEY" ]; then
#     echo "❌ Error: ANTHROPIC_API_KEY environment variable is not set"
#     echo "Please set your Claude API key:"
#     echo "export ANTHROPIC_API_KEY='your-api-key-here'"

if [ -z "$GOOGLE_API_KEY" ] && [ -z "$GEMINI_API_KEY" ] && [ -z "$ANTHROPIC_API_KEY" ]; then
    echo "❌ Error: GOOGLE_API_KEY or GEMINI_API_KEY environment variable is not set"
    echo "Please set your Google API key for Gemini:"
    echo "export GOOGLE_API_KEY='your-api-key-here'"
    echo "or"
    echo "export GEMINI_API_KEY='your-api-key-here'"
    exit 1
fi

# Default repository if not specified
DEFAULT_REPO="is-odd"
REPO_ARG="${1:-$DEFAULT_REPO}"

# Check if first argument is a special flag (h, help, dry-run, force, etc.)
if [[ "$1" == "h" ]] || [[ "$1" == "help" ]]; then
    echo "📚 Single Repository Investigation (Local Testing) Help"
    echo ""
    echo "Usage: mise single [REPO_NAME_OR_URL] [ARGUMENTS]"
    echo ""
    echo "Repository Argument:"
    echo "  REPO_NAME_OR_URL                         Repository name from repos.json or direct GitHub URL"
    echo "                                           Default: is-odd"
    echo ""
    echo "Arguments (can be used in any order):"
    echo "  force                                    Forces investigation ignoring cache"
    echo "  force-section SECTION_NAME               Force re-execution of specific section"
    echo "  model MODEL_NAME                         Override Gemini model to use"
    echo "  max-tokens NUMBER                        Override max tokens (100-100000)"
    echo "  type TYPE                                Override repository type"
    echo "  dry-run                                  Show what would be executed without running"
    echo "  h, help                                  Show this help message"
    echo ""
    echo "Valid Gemini models:"
    echo "  gemini-1.5-pro (default)"
    echo "  gemini-1.5-flash"
    echo "  gemini-1.5-pro-latest"
    echo "  gemini-pro"
    echo ""
    echo "Valid repository types:"
    echo "  generic, backend, frontend, mobile, infra-as-code, libraries"
    echo ""
    echo "Examples:"
    echo "  mise single                                    # Investigate is-odd (default)"
    echo "  mise single is-even                             # Investigate is-even repository"
    echo "  mise single https://github.com/user/repo      # Direct URL"
    echo "  mise single is-odd force                # Force investigation of is-odd"
    echo "  mise single force                             # Force investigation of default (is-odd)"
    echo "  mise single force-section monitoring          # Force only monitoring section"
    echo "  mise single model gemini-1.5-flash     # Use default repo with different model"
    echo "  mise single is-odd type libraries max-tokens 5000"
    echo ""
    kill $SERVER_PID 2>/dev/null
    exit 0
fi

# If first argument is a flag (not a repo), use default repo
if [[ "$1" == "force" ]] || [[ "$1" == "force-section" ]] || [[ "$1" == "dry-run" ]] || [[ "$1" == "model" ]] || [[ "$1" == "max-tokens" ]] || [[ "$1" == "type" ]]; then
    REPO_ARG="$DEFAULT_REPO"
    # Don't shift, process all arguments as flags
    ARGS_TO_PROCESS="$@"
else
    # First argument is the repository, shift it and process the rest
    shift
    ARGS_TO_PROCESS="$@"
fi

echo "🔍 Starting single repository investigation (Local Mode)..."
echo "Repository: $REPO_ARG"

# Parse remaining arguments for configuration overrides
FORCE_FLAG=""
FORCE_SECTION=""
# CLAUDE_MODEL=""  # DISABLED: Commented out in favor of GEMINI_MODEL
GEMINI_MODEL=""
MAX_TOKENS=""
REPO_TYPE=""
DRY_RUN=false

# Process arguments
for arg in $ARGS_TO_PROCESS; do
    case "$arg" in
        force)
            FORCE_FLAG="--force"
            echo "🔄 Force mode enabled - will ignore cache"
            ;;
        force-section)
            # Next argument should be the section name
            FORCE_SECTION_NEXT=true
            ;;
        dry-run)
            echo "🧪 DRY RUN MODE - will not execute investigation"
            DRY_RUN=true
            ;;
        model)
            # Next argument should be the model name
            # CLAUDE_MODEL_NEXT=true  # DISABLED
            GEMINI_MODEL_NEXT=true
            ;;
        max-tokens)
            # Next argument should be the max tokens value
            MAX_TOKENS_NEXT=true
            ;;
        type)
            # Next argument should be the repository type
            REPO_TYPE_NEXT=true
            ;;
        *)
            # Check if this is a value for a previous flag
            if [ "$FORCE_SECTION_NEXT" = true ]; then
                FORCE_SECTION="--force-section=$arg"
                echo "🔧 Force section override: $arg"
                FORCE_SECTION_NEXT=false
            # elif [ "$CLAUDE_MODEL_NEXT" = true ]; then  # DISABLED
            #     CLAUDE_MODEL="--claude-model=$arg"
            #     echo "🤖 Using Claude model: $arg"
            #     CLAUDE_MODEL_NEXT=false
            elif [ "$GEMINI_MODEL_NEXT" = true ]; then
                GEMINI_MODEL="--gemini-model=$arg"
                echo "🤖 Using Gemini model: $arg"
                GEMINI_MODEL_NEXT=false
            elif [ "$MAX_TOKENS_NEXT" = true ]; then
                # Validate max tokens
                if ! [[ "$arg" =~ ^[0-9]+$ ]] || [ "$arg" -lt 100 ] || [ "$arg" -gt 100000 ]; then
                    echo "❌ Error: max-tokens must be a number between 100 and 100000"
                    kill $SERVER_PID 2>/dev/null
                    exit 1
                fi
                MAX_TOKENS="--max-tokens=$arg"
                echo "📝 Using max tokens: $arg"
                MAX_TOKENS_NEXT=false
            elif [ "$REPO_TYPE_NEXT" = true ]; then
                # Validate repository type
                if [[ ! "$arg" =~ ^(generic|backend|frontend|mobile|infra-as-code|libraries)$ ]]; then
                    echo "❌ Error: Invalid repository type: $arg"
                    echo "Valid types: generic, backend, frontend, mobile, infra-as-code, libraries"
                    kill $SERVER_PID 2>/dev/null
                    exit 1
                fi
                REPO_TYPE="--type=$arg"
                echo "📦 Using repository type: $arg"
                REPO_TYPE_NEXT=false
            fi
            ;;
    esac
done

# Start the worker in background
echo "Starting Temporal worker..."
cd src && python -m investigate_worker &
WORKER_PID=$!
sleep 3

# Prepare the command
# CMD="cd src && python -m client investigate-single \"$REPO_ARG\" $FORCE_FLAG $FORCE_SECTION $CLAUDE_MODEL $MAX_TOKENS $REPO_TYPE"  # DISABLED
CMD="cd src && python -m client investigate-single \"$REPO_ARG\" $FORCE_FLAG $FORCE_SECTION $GEMINI_MODEL $MAX_TOKENS $REPO_TYPE"

if [ "$DRY_RUN" = true ]; then
    echo ""
    echo "🧪 DRY RUN - Would execute:"
    echo "   $CMD"
    echo ""
    echo "Configuration:"
    echo "   Repository: $REPO_ARG"
    [ -n "$FORCE_FLAG" ] && echo "   Force: enabled"
    [ -n "$FORCE_SECTION" ] && echo "   Force section: ${FORCE_SECTION#--force-section=}"
    # [ -n "$CLAUDE_MODEL" ] && echo "   Model override: ${CLAUDE_MODEL#--claude-model=}"  # DISABLED
    [ -n "$GEMINI_MODEL" ] && echo "   Model override: ${GEMINI_MODEL#--gemini-model=}"
    [ -n "$MAX_TOKENS" ] && echo "   Max tokens override: ${MAX_TOKENS#--max-tokens=}"
    [ -n "$REPO_TYPE" ] && echo "   Repository type override: ${REPO_TYPE#--type=}"
else
    echo ""
    echo "📊 Configuration:"
    echo "   Repository: $REPO_ARG"
    [ -n "$FORCE_FLAG" ] && echo "   Force: enabled"
    [ -n "$FORCE_SECTION" ] && echo "   Force section: ${FORCE_SECTION#--force-section=}"
    # [ -n "$CLAUDE_MODEL" ] && echo "   Model: ${CLAUDE_MODEL#--claude-model=}"  # DISABLED
    [ -n "$GEMINI_MODEL" ] && echo "   Model: ${GEMINI_MODEL#--gemini-model=}"
    [ -n "$MAX_TOKENS" ] && echo "   Max tokens: ${MAX_TOKENS#--max-tokens=}"
    [ -n "$REPO_TYPE" ] && echo "   Repository type: ${REPO_TYPE#--type=}"
    echo ""
    echo "Running single repository investigation..."
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    
    # Run the workflow
    eval $CMD
fi

# Cleanup
echo ""
echo "Cleaning up..."
kill $WORKER_PID 2>/dev/null
kill $SERVER_PID 2>/dev/null
echo "✅ Single repository investigation complete!"
