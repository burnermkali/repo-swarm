"""
Gemini API integration for the Repository Investigator.

This replaces ClaudeAnalyzer and uses Google's Generative AI SDK.
"""

import google.generativeai as genai
from typing import Optional
from .config import Config


class GeminiAnalyzer:
    """Handles Gemini API interactions for analysis."""
    
    def __init__(self, api_key: str, logger):
        """
        Initialize the Gemini analyzer.
        
        Args:
            api_key: Google API key for Gemini
            logger: Logger instance
        """
        genai.configure(api_key=api_key)
        self.logger = logger
    
    def clean_prompt(self, prompt_template: str) -> str:
        """
        Clean the prompt template by removing version lines and other metadata.
        
        Args:
            prompt_template: Raw prompt template that may contain version headers
            
        Returns:
            Cleaned prompt template ready for Gemini
        """
        if not prompt_template:
            return prompt_template
        
        lines = prompt_template.split('\n')
        
        # Only clean if version line exists at the beginning
        if lines and lines[0].startswith('version'):
            lines = lines[1:]
            self.logger.debug("Removed version line from prompt")
            
            # Remove any leading empty lines after version removal
            while lines and lines[0].strip() == '':
                lines = lines[1:]
            
            cleaned_prompt = '\n'.join(lines)
            self.logger.debug(f"Cleaned prompt ({len(cleaned_prompt)} characters)")
            
            return cleaned_prompt
        else:
            # No version line found, return as-is
            return prompt_template
    
    def analyze_with_context(self, prompt_template: str, repo_structure: str, 
                           previous_context: Optional[str] = None,
                           config_overrides: Optional[dict] = None) -> str:
        """
        Analyze using Gemini with optional context from previous analyses.
        
        Args:
            prompt_template: Prompt template to use
            repo_structure: Repository structure string
            previous_context: Previous analysis results to include as context
            config_overrides: Optional dict with gemini_model, max_tokens overrides
            
        Returns:
            Analysis result from Gemini
        """
        if config_overrides is None:
            config_overrides = {}
        
        # Clean the prompt template first (remove version lines, etc.)
        cleaned_template = self.clean_prompt(prompt_template)
        
        # Replace placeholders in the cleaned prompt
        prompt = cleaned_template.replace("{repo_structure}", repo_structure)
        
        # Add previous context if available
        if previous_context:
            context_section = f"\n\n## Previous Analysis Context\n\n{previous_context}\n\n"
            prompt = prompt.replace("{previous_context}", context_section)
        else:
            # Remove the placeholder if no context
            prompt = prompt.replace("{previous_context}", "")
        
        self.logger.debug(f"Prompt created ({len(prompt)} characters)")
        self.logger.debug(f"Prompt preview (first 1000 chars): {prompt[:1000]}...")
        
        try:
            # Ensure config_overrides is a dict
            if not isinstance(config_overrides, dict):
                config_overrides = {}
            
            # ONLY use gemini-2.5-flash - no fallbacks, no other models
            gemini_model = "gemini-2.5-flash"
            max_tokens = config_overrides.get("max_tokens") or Config.MAX_TOKENS
            
            # Log that we're forcing gemini-2.5-flash
            if config_overrides.get("gemini_model") and config_overrides.get("gemini_model") != "gemini-2.5-flash":
                self.logger.warning(f"Model override requested: {config_overrides.get('gemini_model')}, but forcing gemini-2.5-flash")
            
            self.logger.info("Sending analysis request to Gemini API")
            self.logger.debug(f"Using model: {gemini_model}, max_tokens: {max_tokens}")
            
            # Get the model instance - use gemini-2.5-flash only
            model = genai.GenerativeModel(gemini_model)
            
            # Generate content with the prompt
            # Build generation config only if we have overrides
            generation_config = None
            temperature = config_overrides.get("temperature")
            if max_tokens or temperature is not None:
                config_dict = {}
                if max_tokens:
                    config_dict["max_output_tokens"] = max_tokens
                if temperature is not None:
                    config_dict["temperature"] = temperature
                if config_dict:
                    generation_config = genai.types.GenerationConfig(**config_dict)
            
            response = model.generate_content(
                prompt,
                generation_config=generation_config
            )
            
            # Extract text from response
            analysis_text = response.text
            
            self.logger.info(f"Received analysis from Gemini ({len(analysis_text)} characters)")
            self.logger.debug(f"Analysis preview (first 1000 chars): {analysis_text[:1000]}...")
            
            return analysis_text
            
        except Exception as e:
            self.logger.error(f"Gemini API request failed: {str(e)}")
            raise Exception(f"Failed to get analysis from Gemini: {str(e)}")
    
    def analyze_structure(self, repo_structure: str, prompt_template: str) -> str:
        """
        Analyze repository structure using Gemini.
        
        Args:
            repo_structure: Repository structure string
            prompt_template: Prompt template to use
            
        Returns:
            Analysis result from Gemini
        """
        return self.analyze_with_context(prompt_template, repo_structure, None)

