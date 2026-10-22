# Troubleshooting Guide for claude_usage Gem

## Problem: No Data Showing After Installation

### Quick Diagnosis

After installing the gem, run:

```bash
rake claude_usage:show_project
```

This will show you:
1. Which project name is being tracked
2. All available Claude Code projects in your system
3. How many JSONL files exist for each project
4. Whether your current project matches any Claude Code project

### Common Issues and Solutions

#### Issue 1: Project Name Mismatch

**Symptom:**  
Rake tasks show "No usage data found" even though you've used Claude Code.

**Cause:**  
The Rails app name doesn't match the Claude Code project folder name.

**Solution:**

1. Run `rake claude_usage:show_project` to see available projects
2. Look for the project marked with 👉 (should match your Rails app)
3. If it doesn't match, update `config/initializers/claude_usage.rb`:

```ruby
ClaudeUsage.configure do |config|
  config.project_name = "actual-claude-project-name"  # Use the name from show_project output
end
```

4. Restart your Rails server
5. Run `rake claude_usage:total` again

**Example:**

```bash
$ rake claude_usage:show_project

📁 Tracking project: my-rails-app
   (Rails app name: my-rails-app)

📂 Searching in directories:
   ✅ /Users/username/.config/claude/projects (exists)
      Available projects:
         my-app-dev (12 JSONL files)      ← Your actual project
         other-project (5 JSONL files)
   
   ❌ /Users/username/.claude/projects (not found)

⚠️  No data found for project 'my-rails-app'

💡 Solutions:
   1. Set config.project_name = 'my-app-dev' in your initializer
```

Then update your config:

```ruby
# config/initializers/claude_usage.rb
ClaudeUsage.configure do |config|
  config.project_name = "my-app-dev"  # Match the folder name!
end
```

#### Issue 2: Data in Different Location

**Symptom:**  
`show_project` shows "not found" for both default paths.

**Cause:**  
Claude Code is storing data in a non-standard location.

**Solution:**

1. Find where Claude Code stores your data:

```bash
# Search your home directory
find ~ -name "*.jsonl" -path "*/claude/*" 2>/dev/null | head -5
```

2. Update your configuration:

```ruby
ClaudeUsage.configure do |config|
  config.claude_paths = [
    File.expand_path("~/path/to/your/claude/projects")
  ]
end
```

#### Issue 3: No JSONL Files

**Symptom:**  
Project folder exists but shows "0 JSONL files".

**Cause:**  
You haven't actually used Claude Code with this project yet, or logs haven't been created.

**Solution:**

1. Use Claude Code with your project
2. Make at least one coding request
3. Wait a moment for logs to be written
4. Run `rake claude_usage:show_project` again

#### Issue 4: Cache Expiry Error

**Symptom:**  
Error about `1.hour` not defined.

**Cause:**  
Old initializer template used `1.hour` instead of seconds.

**Solution:**

Update `config/initializers/claude_usage.rb`:

```ruby
# Change from:
# config.cache_expiry = 1.hour

# To:
config.cache_expiry = 3600  # 1 hour in seconds
```

## Web Interface Not Showing Data

### Check Routes

Verify routes are mounted:

```bash
rails routes | grep claude_usage
```

Should show:
```
claude_usage_engine        /claude-usage            ClaudeUsage::Engine
```

### Check URL

Visit:
```
http://localhost:3000/claude-usage
```

NOT:
```
http://localhost:3000/claude_usage  ❌ (wrong - underscore)
```

### Check Logs

Look at Rails logs when visiting the page:

```bash
tail -f log/development.log
```

Look for errors related to ClaudeUsage.

## Pricing Not Loading

### Issue: Cost Showing $0.00 Despite Having Tokens

**Symptom:**  
Running `rake claude_usage:total` shows tokens (e.g., 21M+ tokens) but cost is $0.0000.

**Diagnosis:**

Run the debug pricing task:

```bash
rake claude_usage:debug_pricing
```

This will show:
- All models found in your usage data
- Whether pricing was found for each model
- What provider prefixes were tried
- Fallback models attempted
- Suggestions for fixing

**Common Causes:**

1. **New Claude 4.5 Models Not in LiteLLM Database Yet**
   - Model names like `claude-haiku-4-5-20251001` or `claude-sonnet-4-5-20250929`
   - LiteLLM database may not have these exact model names
   
2. **Model Name Mismatch**
   - Claude Code uses format: `claude-haiku-4-5-20251001`
   - LiteLLM might use: `claude-3.5-haiku-20241022` or similar
   
3. **Stale Pricing Cache**
   - Old cached pricing data doesn't include new models

**Solutions:**

**Solution 1: Let Fallback Handle It**

The gem now automatically falls back to similar model pricing:
- `claude-haiku-4-5-*` → Falls back to Claude 3.5 Haiku pricing
- `claude-sonnet-4-5-*` → Falls back to Claude 3.5 Sonnet pricing

This should happen automatically. If not:

**Solution 2: Clear Cache and Retry**

```bash
# Clear the pricing cache
rake claude_usage:clear_cache

# Fetch fresh pricing
rake claude_usage:total
```

**Solution 3: Check LiteLLM Database**

Visit the pricing database directly:
```
https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json
```

Search for your model name (e.g., `claude-haiku` or `claude-sonnet-4`) to see what key names are used.

**Solution 4: Wait for LiteLLM Update**

If models are very new (released in last few days), they may not be in LiteLLM yet. The fallback to similar models provides reasonable cost estimates in the meantime.

### Issue: Pricing API Fails

**Solution 1: Clear Cache**

```bash
rake claude_usage:clear_cache
```

**Solution 2: Use Offline Mode**

```ruby
ClaudeUsage.configure do |config|
  config.offline_mode = true
end
```

Note: This requires pricing to have been cached at least once.

**Solution 3: Check Internet Connection**

```bash
curl https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json
```

## Testing Your Setup Step-by-Step

### Step 1: Verify Installation

```bash
# In your Rails app
bundle list | grep claude_usage
```

Should show: `claude_usage (0.1.0)`

### Step 2: Check Configuration

```bash
rails console
```

```ruby
ClaudeUsage.configuration.project_name
# => nil (will use Rails.root.basename)

Rails.root.basename.to_s
# => "my-rails-app"  (this is what will be used)
```

### Step 3: Check File Access

```ruby
reader = ClaudeUsage::FileReader.new(project_name: 'my-rails-app')
entries = reader.read_usage_data
puts "Found #{entries.size} entries"
```

### Step 4: Check Aggregation

```ruby
aggregator = ClaudeUsage::UsageAggregator.new
totals = aggregator.total_usage
puts totals.inspect
```

### Step 5: Test Cost Calculation

```ruby
calculator = ClaudeUsage::CostCalculator.new
entry = {
  model: 'claude-sonnet-4-20250514',
  input_tokens: 1000,
  output_tokens: 500,
  cache_creation_tokens: 0,
  cache_read_tokens: 0,
  pre_calculated_cost: nil
}
cost = calculator.calculate_cost(entry)
puts "Cost: $#{cost}"
```

## Getting More Debug Information

### Enable Verbose Logging

Create a custom rake task:

```ruby
# lib/tasks/claude_debug.rake
namespace :claude_usage do
  task debug: :environment do
    project_name = ClaudeUsage.configuration.project_name || Rails.root.basename.to_s
    
    puts "🔍 Debug Information"
    puts "=" * 80
    puts "Project name: #{project_name}"
    puts "Claude paths: #{(ClaudeUsage.configuration.claude_paths || ClaudeUsage::FileReader::CLAUDE_PATHS).inspect}"
    puts "Cache expiry: #{ClaudeUsage.configuration.cache_expiry}"
    puts "Offline mode: #{ClaudeUsage.configuration.offline_mode}"
    puts ""
    
    reader = ClaudeUsage::FileReader.new(project_name: project_name)
    entries = reader.read_usage_data
    
    puts "Found #{entries.size} entries"
    if entries.any?
      puts "\nFirst entry:"
      puts entries.first.inspect
      puts "\nLast entry:"
      puts entries.last.inspect
    end
  end
end
```

Run:
```bash
rake claude_usage:debug
```

## Still Having Issues?

### Check File Permissions

```bash
ls -la ~/.config/claude/projects/
ls -la ~/.claude/projects/
```

Make sure files are readable.

### Verify JSONL Format

```bash
# Look at a sample file
head -1 ~/.config/claude/projects/your-project/*.jsonl | jq .
```

Should show valid JSON with fields like:
- `timestamp`
- `message.model`
- `message.usage.input_tokens`
- etc.

### Contact Support

If none of these solutions work:

1. Run `rake claude_usage:show_project` and save the output
2. Check `rails console` output from Step 3 above
3. Open an issue at: https://github.com/Shoebtamboli/claude_usage/issues

Include:
- Output from `rake claude_usage:show_project`
- Your Rails version
- Your Ruby version
- Any error messages from logs

## Quick Reference

```bash
# Diagnose setup
rake claude_usage:show_project

# Show usage (if data exists)
rake claude_usage:total

# View daily breakdown
rake claude_usage:daily

# Clear pricing cache
rake claude_usage:clear_cache

# Web interface
http://localhost:3000/claude-usage

# JSON API
http://localhost:3000/claude-usage/json
```
