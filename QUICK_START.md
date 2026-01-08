# Quick Start for cybota_playwright

## 🚀 3-Step Setup

### 1. Configure Environment
```bash
# Run the interactive setup wizard
mise get-started

# OR manually create .env.local
cp env.example .env.local
# Edit .env.local and add: ANTHROPIC_API_KEY=your-key-here
```

**Get API Key:** https://console.anthropic.com/

### 2. Add Your Repository

Edit `prompts/repos.json` and update the `cybota-playwright` entry with your actual GitHub URL:

```json
"cybota-playwright": {
  "url": "https://github.com/YOUR_USERNAME/cybota_playwright",
  "description": "Playwright test automation framework for QA",
  "type": "libraries"
}
```

### 3. Run Investigation

```bash
# Test single repository first
mise investigate-one cybota-playwright

# Or use direct URL
mise investigate-one https://github.com/YOUR_USERNAME/cybota_playwright

# Once working, analyze all repos
mise investigate-all
```

## 📍 Results Location

After investigation, find your architecture file at:
```
temp/cybota-playwright.arch.md
```

## ❓ Need Help?

See `SETUP_GUIDE.md` for detailed instructions.

