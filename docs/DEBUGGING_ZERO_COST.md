# Debugging Zero Cost Issue

## Problem
When running `rake claude_usage:total`, you see tokens (e.g., 21M+) but cost shows $0.0000.

## What I Fixed

### 1. Added Warning in Total Report
The `rake claude_usage:total` task now shows a warning when cost is $0 but tokens exist:
```
⚠️  Cost is $0 - model pricing may not be available
Run: rake claude_usage:debug_pricing
```

### 2. Created Debug Pricing Task
New rake task to diagnose pricing issues:
```bash
rake claude_usage:debug_pricing
```

This shows:
- All models found in your usage data
- Whether pricing was found for each model
- What provider prefixes were tried
- Suggestions for fixing the issue

### 3. Improved Model Matching
Updated `LiteLLMPricingFetcher` to handle Claude 4.5 models:

**Your models:**
- `claude-haiku-4-5-20251001`
- `claude-sonnet-4-5-20250929`

**Fallback strategy:**
1. Try direct match
2. Try with provider prefixes (anthropic/, etc.)
3. For Haiku 4.5: fall back to Claude 3.5 Haiku or 3 Haiku pricing
4. For Sonnet 4.5: fall back to Claude 3.5 Sonnet pricing
5. Fuzzy match as last resort

## Testing Instructions

### Step 1: Install Updated Gem
```bash
cd /Users/shoebtamboli/Desktop/github/ecommerce
gem uninstall claude_usage
gem install /Users/shoebtamboli/Desktop/github/claude_usage/claude_usage-0.1.0.gem
```

### Step 2: Restart Rails Console/Server
```bash
# Kill any running rails processes
spring stop  # if using Spring

# Restart console
rails console
```

### Step 3: Run Debug Task
```bash
rake claude_usage:debug_pricing
```

**Expected output:**
```
🔬 Debugging Model Pricing
================================================================================

📋 Models in your usage data:
   - claude-haiku-4-5-20251001
   - claude-sonnet-4-5-20250929
   - <synthetic>

🤖 Model: claude-haiku-4-5-20251001
   ----------------------------------------------------------------------------
   ✅ Pricing found!
   Input:          $0.000001 per token
   Output:         $0.000005 per token
   Cache Creation: $0.0000012 per token
   Cache Read:     $0.0000001 per token
   
   (or)
   
   ❌ No pricing found!
   This model will contribute $0 to cost calculations
   
   Debugging info:
   - Tried model name: claude-haiku-4-5-20251001
   - Provider prefixes attempted:
     * anthropic/claude-haiku-4-5-20251001
     * claude-3-5-claude-haiku-4-5-20251001
     ...
```

### Step 4: Check Total Usage Again
```bash
rake claude_usage:total
```

If pricing is found, you should now see a non-zero cost!

## If Still $0.0000

### Option 1: Fetch Latest LiteLLM Pricing
```bash
# Clear the cache to fetch fresh pricing data
rake claude_usage:clear_cache

# Then run total again
rake claude_usage:total
```

### Option 2: Add Custom Pricing
If the models are too new for LiteLLM, add pricing manually in `config/initializers/claude_usage.rb`:

```ruby
ClaudeUsage.configure do |config|
  config.project_name = "-Users-shoebtamboli-Desktop-github-ecommerce"
  config.cache_expiry = 3600
  
  # Add custom pricing as fallback
  # Note: This would require a code enhancement to support custom pricing
  # For now, the fallback to Claude 3.5 models should work
end
```

### Option 3: Check LiteLLM Database Directly
Visit: https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json

Search for:
- `claude-haiku`
- `claude-sonnet`
- `4-5` or `4.5`

Find the exact key names used and let me know - I can add them to the fallback list.

## Understanding the Models

- `<synthetic>`: These are system/internal messages, not billable
- `claude-haiku-4-5-*`: Very fast, low-cost model (newest version)
- `claude-sonnet-4-5-*`: Balanced performance (newest version)

The `4-5` refers to Claude 4.5, which might be:
- Listed as `claude-3.5-*` in LiteLLM (legacy naming)
- Not yet in LiteLLM database (too new)
- Requires exact date suffix matching

## Expected Cost Ranges

For 21.4M tokens with Claude Haiku 4.5:
- Input (6.8K): ~$0.01
- Output (679): ~$0.003
- Cache Creation (1.27M): ~$0.002
- Cache Read (20.1M): ~$0.002

**Total: ~$0.02** (approximate, depends on actual pricing)

## Next Steps

1. Run the debug task and share the output
2. If no pricing found, check LiteLLM database for model names
3. I can add more fallback models or implement custom pricing
