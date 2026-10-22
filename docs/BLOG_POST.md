# Track Your Claude Code Costs in Rails with the ClaudeUsage Gem

If you're using Claude Code to build your Rails applications, you've probably wondered: "How much is this actually costing me?" With AI-powered development becoming increasingly popular, keeping track of token usage and costs is essential for budgeting and understanding your AI development expenses.

That's where the **ClaudeUsage gem** comes in. It's a Rails engine that automatically tracks your Claude Code usage, calculates costs using real-time pricing data, and presents everything in a beautiful, easy-to-use interface.

## The Problem: Invisible AI Development Costs

When you're deep in development mode with Claude Code helping you build features, refactor code, and debug issues, it's easy to lose track of how many tokens you're consuming. Unlike traditional development tools with fixed pricing, AI models charge per token, and costs can add up quickly—especially when working with more powerful models.

Without proper tracking, you might:
- Be surprised by your bill at the end of the month
- Not know which projects are consuming the most tokens
- Miss opportunities to optimize your AI usage
- Lack data to justify AI development costs to stakeholders

## The Solution: Automatic Usage Tracking

The ClaudeUsage gem solves this by automatically reading Claude Code's JSONL log files, fetching current pricing from LiteLLM, and giving you real-time insights into your usage. No manual tracking, no spreadsheets—just install the gem and get immediate visibility into your AI development costs.

## Key Features

### 🤖 Zero Configuration
The gem automatically detects your Rails project name and starts tracking immediately. No complex setup required.

### 💰 Accurate Cost Calculation
- Fetches up-to-date pricing from LiteLLM API
- Supports tiered pricing (200k+ tokens get different rates)
- Tracks cache creation and cache read tokens separately
- Handles multiple Claude models (Opus, Sonnet, Haiku)

### 📊 Multiple Interfaces
- **Beautiful Web UI** - Modern, responsive dashboard at `/claude-usage`
- **JSON API** - Programmatic access for integrations
- **Rake Tasks** - CLI commands for quick reports
- **Ruby API** - Direct access in your Rails code

### ⚡ Smart Caching
Pricing data is cached for an hour by default, reducing API calls while keeping costs accurate. You can also enable offline mode to use only cached pricing.

## Installation and Setup

Getting started is incredibly simple. Add the gem to your Gemfile in the development group:

```ruby
group :development do
  gem 'claude_usage'
end
```

Install it:

```bash
bundle install
rails generate claude_usage:install
```

The most important step after installation is verifying your setup:

```bash
rake claude_usage:show_project
```

This command shows you which project is being tracked and lists all available Claude Code projects on your system. If the detected project name doesn't match, you can easily update it in `config/initializers/claude_usage.rb`:

```ruby
ClaudeUsage.configure do |config|
  config.project_name = "your-actual-project-name"
end
```

That's it! Start your Rails server and visit `http://localhost:3000/claude-usage` to see your usage data.

## Using the Web Interface

The web interface provides an at-a-glance view of your Claude Code usage:

- **Total Statistics**: Overall cost, total tokens consumed, and models used
- **Daily Breakdown**: Day-by-day usage showing trends and patterns
- **Token Details**: Input tokens, output tokens, cache creation, and cache read tokens
- **Cost Analysis**: Real-time cost calculations based on current pricing

This makes it easy to spot usage spikes, understand which days had the most AI-assisted development, and track costs over time.

## CLI Commands for Quick Insights

Sometimes you just want a quick terminal report. The gem includes several rake tasks:

### Daily Usage Report
```bash
rake claude_usage:daily
```

Shows a formatted breakdown of usage by day, including token counts, costs, and models used.

### Total Usage Summary
```bash
rake claude_usage:total
```

Displays aggregate statistics: total cost, total tokens (broken down by type), days active, and all models used.

### Debug Pricing Issues
```bash
rake claude_usage:debug_pricing
```

If you see $0 costs, this command helps diagnose pricing lookup issues and shows which models are in your usage data.

## Programmatic Access

For advanced use cases, you can access usage data directly in your Rails code:

```ruby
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

This opens up possibilities for custom integrations, budget alerts, and analytics.

## Real-World Use Cases

### Budget Monitoring Dashboard
Integrate Claude usage into your admin dashboard to keep stakeholders informed about AI development costs:

```ruby
class Admin::DashboardController < ApplicationController
  def index
    @claude_usage = ClaudeUsage::UsageAggregator.new.total_usage
  end
end
```

### Automated Cost Alerts
Set up a rake task to alert you when usage exceeds your budget:

```ruby
task alert: :environment do
  totals = ClaudeUsage::UsageAggregator.new.total_usage
  budget = 100.00

  if totals[:total_cost] > budget
    UsageMailer.budget_alert(totals[:total_cost], budget).deliver_now
    puts "⚠️  Alert sent! Usage: $#{totals[:total_cost]} exceeds budget"
  end
end
```

### Weekly Team Reports
Send your team weekly reports on AI development usage:

```ruby
class UsageMailer < ApplicationMailer
  def weekly_report
    @usage = ClaudeUsage::UsageAggregator.new.daily_usage.first(7)
    @totals = ClaudeUsage::UsageAggregator.new.total_usage

    mail(to: 'team@example.com', subject: 'Weekly Claude Usage Report')
  end
end
```

### JSON API for External Tools
Use the JSON endpoint to pull usage data into your existing analytics tools:

```bash
curl http://localhost:3000/claude-usage/json
```

The response includes daily breakdowns and totals, perfect for feeding into your monitoring systems.

## How It Works Under the Hood

The gem is elegantly simple:

1. **Reads JSONL Files**: Claude Code stores usage logs at `~/.config/claude/projects/{project_name}/{sessionId}.jsonl`
2. **Fetches Pricing**: Gets current pricing from the LiteLLM API (which maintains pricing for all major AI models)
3. **Calculates Costs**: Applies the correct pricing, including tiered rates and cache pricing
4. **Caches Results**: Stores pricing data to minimize API calls
5. **Displays Data**: Presents everything through web UI, JSON API, and CLI

The gem respects Rails conventions and integrates seamlessly into your existing application without requiring database migrations or complex configuration.

## Configuration Options

While the gem works with zero configuration, you can customize it:

```ruby
ClaudeUsage.configure do |config|
  # Custom project name
  config.project_name = "my-rails-app"

  # Custom Claude paths
  config.claude_paths = [
    File.expand_path("~/.config/claude/projects"),
    File.expand_path("~/.claude/projects")
  ]

  # Pricing cache expiry (default: 1 hour)
  config.cache_expiry = 1.hour

  # Offline mode (use cached pricing only)
  config.offline_mode = false
end
```

## Why This Matters

As AI-assisted development becomes more prevalent, understanding and managing AI costs becomes crucial. The ClaudeUsage gem provides the visibility you need to:

- **Make Informed Decisions**: Know which projects or features consume the most tokens
- **Optimize Usage**: Identify patterns and optimize your Claude Code interactions
- **Budget Accurately**: Predict future costs based on historical usage
- **Justify ROI**: Show stakeholders the cost vs. productivity benefits of AI development
- **Avoid Surprises**: Get alerts before costs exceed your budget

## Getting Started Today

The ClaudeUsage gem is open source and available on GitHub. Here's how to get started:

1. **Install the gem**: Add it to your Gemfile and run `bundle install`
2. **Run the generator**: `rails generate claude_usage:install`
3. **Verify setup**: `rake claude_usage:show_project`
4. **View your usage**: Visit `http://localhost:3000/claude-usage`

The gem requires Rails 6.0+ and Ruby 3.2+, and integrates seamlessly with existing Rails applications.

## Contributing and Support

The project welcomes contributions! Whether you've found a bug, have a feature request, or want to contribute code:

- **Report bugs**: Use the Bug Report template on GitHub
- **Request features**: Submit a Feature Request
- **Contribute code**: Fork the repo and submit a Pull Request
- **Ask questions**: Check the troubleshooting guide or open an issue

The project includes comprehensive documentation:
- Troubleshooting guide for common issues
- Rails integration guide for best practices
- Usage examples for various scenarios
- Security guidelines

## Conclusion

If you're using Claude Code to build Rails applications, the ClaudeUsage gem is an essential tool for understanding and managing your AI development costs. With automatic tracking, real-time pricing, and multiple interfaces for accessing data, you'll have complete visibility into your Claude usage.

The best part? It takes less than 5 minutes to install and requires zero configuration to get started.

Try it today and take control of your AI development costs!

---

**Links:**
- GitHub: https://github.com/Shoebtamboli/claude_usage
- RubyGems: https://rubygems.org/gems/claude_usage
- Documentation: Check the `/docs` folder in the repository

**Made with ❤️ for Rails developers using Claude Code**
