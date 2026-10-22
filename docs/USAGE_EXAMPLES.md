# Usage Examples for claude_usage Gem

## Installation in a Rails App

```ruby
# Gemfile
gem 'claude_usage', path: '/Users/shoebtamboli/Desktop/github/claude_usage'
# Or after publishing:
# gem 'claude_usage'
```

```bash
bundle install
rails generate claude_usage:install

# IMPORTANT: Verify setup immediately
rake claude_usage:show_project

# If project name doesn't match, update config/initializers/claude_usage.rb

# Debug pricing issues if cost shows $0
rake claude_usage:debug_pricing
```

## Configuration

```ruby
# config/initializers/claude_usage.rb
ClaudeUsage.configure do |config|
  # EXAMPLE: For the ecommerce project
  # Claude Code stored it as: -Users-shoebtamboli-Desktop-github-ecommerce
  # So set it exactly as shown in rake claude_usage:show_project output:
  config.project_name = "-Users-shoebtamboli-Desktop-github-ecommerce"
  
  # Or for a different project, use the exact folder name from the rake output
  # config.project_name = "your-exact-folder-name-from-show_project"
  
  # Use offline mode (only cached pricing)
  # config.offline_mode = false
  
  # Set cache expiry (default: 3600 seconds = 1 hour)
  # config.cache_expiry = 3600
end
```

## Web Interface

After installation, visit:
```
http://localhost:3000/claude-usage
```

Features:
- 📊 Total usage statistics
- 📅 Daily breakdown
- 💰 Cost calculations with tiered pricing
- 🤖 Model usage tracking
- ⚡ Cache token analytics

## JSON API

Get programmatic access to usage data:

```bash
curl http://localhost:3000/claude-usage/json
```

Response format:
```json
{
  "daily": [
    {
      "date": "2025-12-19",
      "input_tokens": 150000,
      "output_tokens": 50000,
      "cache_creation_tokens": 10000,
      "cache_read_tokens": 80000,
      "total_tokens": 290000,
      "cost": 1.2345,
      "models_used": ["claude-sonnet-4-20250514"],
      "request_count": 42
    }
  ],
  "totals": {
    "total_input_tokens": 500000,
    "total_output_tokens": 200000,
    "total_cache_creation_tokens": 50000,
    "total_cache_read_tokens": 300000,
    "total_tokens": 1050000,
    "total_cost": 4.5678,
    "models_used": ["claude-sonnet-4-20250514", "claude-opus-4-20250514"],
    "first_usage": "2025-12-01",
    "last_usage": "2025-12-19",
    "days_active": 15
  },
  "timestamp": "2025-12-19T15:30:00.000Z"
}
```

## Rake Tasks

### Show Daily Usage Report

```bash
rake claude_usage:daily
```

Output:
```
🤖 Claude Code - Daily Usage Report
================================================================================

📅 2025-12-19
   Input Tokens:            150000
   Output Tokens:            50000
   Cache Creation:           10000
   Cache Read:               80000
   Total Tokens:            290000
   Cost:                   $1.2345
   Requests:                    42
   Models:              claude-sonnet-4-20250514
```

### Show Total Usage

```bash
rake claude_usage:total
```

Output:
```
🤖 Claude Code - Total Usage Report
================================================================================

💰 Cost:                  $4.5678
📊 Total Tokens:          1,050,000
   - Input:               500,000
   - Output:              200,000
   - Cache Creation:       50,000
   - Cache Read:          300,000
📅 Days Active:           15
🤖 Models Used:           claude-sonnet-4-20250514, claude-opus-4-20250514
```

### Clear Pricing Cache

```bash
rake claude_usage:clear_cache
```

### Show Project Being Tracked

```bash
rake claude_usage:show_project
```

Output:
```
📁 Tracking project: my-awesome-app

📂 Looking in directories:
   ✅ /Users/username/.config/claude/projects/my-awesome-app
   ❌ /Users/username/.claude/projects/my-awesome-app
```

### Debug Pricing Issues

```bash
rake claude_usage:debug_pricing
```

Output:
```
🔬 Debugging Model Pricing
================================================================================

📋 Models in your usage data:
   - claude-haiku-4-5-20251001
   - claude-sonnet-4-5-20250929

🤖 Model: claude-haiku-4-5-20251001
   ----------------------------------------------------------------------------
   ✅ Pricing found!
   Input:          $0.000001 per token
   Output:         $0.000005 per token
   Cache Creation: $0.0000012 per token
   Cache Read:     $0.0000001 per token
   (Found via fallback: claude-3-5-haiku-20241022)
```

## Programmatic Usage in Ruby

### Get Usage Data

```ruby
# In your Rails console or code
aggregator = ClaudeUsage::UsageAggregator.new

# Get daily breakdown
daily_usage = aggregator.daily_usage
daily_usage.each do |day|
  puts "#{day[:date]}: #{day[:total_tokens]} tokens, $#{day[:cost]}"
end

# Get totals
totals = aggregator.total_usage
puts "Total cost: $#{totals[:total_cost]}"
puts "Total tokens: #{totals[:total_tokens]}"
puts "Models: #{totals[:models_used].join(', ')}"
```

### Calculate Cost for Custom Data

```ruby
calculator = ClaudeUsage::CostCalculator.new

entry = {
  model: 'claude-sonnet-4-20250514',
  input_tokens: 100_000,
  output_tokens: 50_000,
  cache_creation_tokens: 10_000,
  cache_read_tokens: 50_000,
  pre_calculated_cost: nil # or actual cost if available
}

cost = calculator.calculate_cost(entry)
puts "Cost: $#{cost}"
```

### Fetch Latest Pricing

```ruby
fetcher = ClaudeUsage::LiteLLMPricingFetcher.new

# Get all pricing data
pricing_data = fetcher.fetch_pricing_data
puts "Loaded pricing for #{pricing_data.keys.size} models"

# Get pricing for specific model
model_pricing = fetcher.get_model_pricing('claude-sonnet-4-20250514')
puts "Input cost per token: #{model_pricing[:input_cost_per_token]}"
puts "Output cost per token: #{model_pricing[:output_cost_per_token]}"
```

### Read Usage Files Directly

```ruby
reader = ClaudeUsage::FileReader.new(project_name: 'my-app')
entries = reader.read_usage_data

puts "Found #{entries.size} usage entries"
entries.first(5).each do |entry|
  puts "#{entry[:timestamp]}: #{entry[:model]} - #{entry[:input_tokens]} in, #{entry[:output_tokens]} out"
end
```

## Advanced Configuration

### Multiple Projects (Future Feature)

Currently tracks one project at a time. For multiple projects, you can:

```ruby
# Track project A
aggregator_a = ClaudeUsage::UsageAggregator.new(project_name: 'project-a')
totals_a = aggregator_a.total_usage

# Track project B
aggregator_b = ClaudeUsage::UsageAggregator.new(project_name: 'project-b')
totals_b = aggregator_b.total_usage

# Combine results
combined_cost = totals_a[:total_cost] + totals_b[:total_cost]
```

### Custom Claude Paths

```ruby
ClaudeUsage.configure do |config|
  config.claude_paths = [
    File.expand_path("~/custom/claude/path"),
    File.expand_path("~/.config/claude/projects"),
    File.expand_path("~/.claude/projects")
  ]
end
```

### Offline Mode for No Internet

```ruby
ClaudeUsage.configure do |config|
  config.offline_mode = true  # Uses only cached pricing
end
```

## Integration Examples

### Display in Admin Dashboard

```ruby
# app/controllers/admin/dashboard_controller.rb
class Admin::DashboardController < ApplicationController
  def index
    @claude_usage = ClaudeUsage::UsageAggregator.new.total_usage
  end
end
```

```erb
<!-- app/views/admin/dashboard/index.html.erb -->
<div class="claude-usage-widget">
  <h3>Claude Code Usage This Month</h3>
  <p>Cost: $<%= sprintf('%.2f', @claude_usage[:total_cost]) %></p>
  <p>Tokens: <%= number_with_delimiter(@claude_usage[:total_tokens]) %></p>
</div>
```

### Email Reports

```ruby
# app/mailers/usage_mailer.rb
class UsageMailer < ApplicationMailer
  def weekly_report
    @usage = ClaudeUsage::UsageAggregator.new.daily_usage.first(7)
    @totals = ClaudeUsage::UsageAggregator.new.total_usage
    
    mail(to: 'team@example.com', subject: 'Weekly Claude Usage Report')
  end
end
```

### Cost Alerts

```ruby
# lib/tasks/claude_usage_alerts.rake
namespace :claude_usage do
  desc "Check if usage exceeds budget"
  task alert: :environment do
    totals = ClaudeUsage::UsageAggregator.new.total_usage
    budget = 100.00 # $100 budget
    
    if totals[:total_cost] > budget
      UsageMailer.budget_alert(totals[:total_cost], budget).deliver_now
      puts "⚠️  Alert sent! Usage: $#{totals[:total_cost]} exceeds budget: $#{budget}"
    else
      puts "✅ Under budget: $#{totals[:total_cost]} / $#{budget}"
    end
  end
end
```

## Troubleshooting

### No Data Showing

1. Check project name matches Claude Code:
   ```bash
   rake claude_usage:show_project
   ```

2. Verify JSONL files exist:
   ```bash
   ls -la ~/.config/claude/projects/*/
   ```

3. Check configuration:
   ```ruby
   # In rails console
   ClaudeUsage.configuration.project_name
   ```

### Pricing Not Loading

1. Clear cache and retry:
   ```bash
   rake claude_usage:clear_cache
   ```

2. Check internet connection

3. Enable offline mode if needed:
   ```ruby
   ClaudeUsage.configuration.offline_mode = true
   ```

### Performance Issues

- Increase cache expiry for less frequent API calls
- Use offline mode in production
- Filter date ranges programmatically before displaying

---

For more help, visit: https://github.com/Shoebtamboli/claude_usage
