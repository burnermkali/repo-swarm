#!/usr/bin/env python3
"""Quick test script to verify Gemini API setup"""
import os
import sys

# Load environment variables from .env.local
try:
    with open('.env.local', 'r') as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith('#') and '=' in line:
                key, value = line.split('=', 1)
                os.environ[key.strip()] = value.strip()
except FileNotFoundError:
    print("⚠️  .env.local not found, using environment variables")

# Set API key directly
api_key = "AIzaSyAuWYr7TTVU7lQZeLzQq_0nfRKOeyT6yRU"
os.environ['GOOGLE_API_KEY'] = api_key

print("🔍 Testing Gemini API setup...")
print(f"API Key (first 20 chars): {api_key[:20]}...")

try:
    import google.generativeai as genai
    print("✅ google-generativeai module imported successfully")
    
    genai.configure(api_key=api_key)
    print("✅ Gemini API configured")
    
    # Test with a simple model list
    models = genai.list_models()
    model_names = [m.name for m in models if 'generateContent' in m.supported_generation_methods]
    print(f"✅ Available Gemini models: {', '.join(model_names[:5])}")
    
    # Test a simple generation with Gemini 2.5 Flash
    try:
        model = genai.GenerativeModel('gemini-2.5-flash')
        response = model.generate_content("Say 'Hello, Gemini!' in one word.")
        print(f"✅ Test generation successful with gemini-2.5-flash: {response.text}")
    except Exception as e:
        # Fallback to 2.0 flash if 2.5 doesn't exist
        print(f"⚠️  gemini-2.5-flash not available, trying gemini-2.0-flash-exp: {e}")
        try:
            model = genai.GenerativeModel('gemini-2.0-flash-exp')
            response = model.generate_content("Say 'Hello, Gemini!' in one word.")
            print(f"✅ Test generation successful with gemini-2.0-flash-exp: {response.text}")
        except Exception as e2:
            # Final fallback to 1.5 flash
            print(f"⚠️  gemini-2.0-flash-exp not available, trying gemini-1.5-flash: {e2}")
            model = genai.GenerativeModel('gemini-1.5-flash')
            response = model.generate_content("Say 'Hello, Gemini!' in one word.")
            print(f"✅ Test generation successful with gemini-1.5-flash: {response.text}")
    
    print("\n✅ All Gemini API tests passed!")
    print("🚀 Ready to test with ZPW repository")
    
except ImportError as e:
    print(f"❌ Error: google-generativeai not installed: {e}")
    print("   Run: mise dev-dependencies")
    sys.exit(1)
except Exception as e:
    print(f"❌ Error testing Gemini API: {e}")
    sys.exit(1)

