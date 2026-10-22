# Rails Integration Guide: Claude Code Usage Tracking

This guide shows you how to integrate Claude Code usage tracking into your Rails application, allowing you to display token usage and costs directly on a web route.

## Overview

This integration reads Claude Code's JSONL log files, calculates token usage and costs, and displays them in your Rails application. The implementation is based on the ccusage codebase logic adapted for Ruby/Rails.

---

## Understanding LiteLLM Pricing Integration

### What is LiteLLM?

[LiteLLM](https://github.com/BerriAI/litellm) is an open-source library that provides:
- Unified interface to 100+ LLM providers (OpenAI, Anthropic, Google, etc.)
- **Centralized pricing database** for all supported models
- Consistent input/output format across providers
- Cost tracking and spend management

### How ccusage Uses LiteLLM

The ccusage project uses LiteLLM's public pricing database to get up-to-date model pricing:

**LiteLLM Pricing Database URL:**
```
https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json
```

This JSON file contains pricing information for all supported models, including:
- `input_cost_per_token` - Cost per input token
- `output_cost_per_token` - Cost per output token
- `cache_creation_input_token_cost` - Cost for cache creation
- `cache_read_input_token_cost` - Cost for cache reading
- Tiered pricing fields (for models with >200k token context)
- Model context limits

**Example pricing entry from LiteLLM:**
```json
{
  "claude-sonnet-4-20250514": {
    "input_cost_per_token": 0.000003,
    "output_cost_per_token": 0.000015,
    "cache_creation_input_token_cost": 0.00000375,
    "cache_read_input_token_cost": 0.0000003,
    "input_cost_per_token_above_200k_tokens": 0.000006,
    "output_cost_per_token_above_200k_tokens": 0.00003,
    "max_input_tokens": 200000
  }
}
```

### Benefits of Using LiteLLM

1. **Always Up-to-Date**: Pricing automatically reflects latest changes from providers
2. **No Manual Updates**: Don't need to hardcode or manually update pricing
3. **Multiple Models**: Supports 100+ models across different providers
4. **Provider Agnostic**: Works with any model that LiteLLM supports
5. **Community Maintained**: Open-source project with active maintenance

### How the Rails Implementation Works

1. **Fetch Pricing**: Downloads pricing JSON from LiteLLM's GitHub repository
2. **Cache Results**: Stores pricing in Rails cache for 1 hour to avoid repeated API calls
3. **Model Matching**: Uses provider prefixes to find correct pricing (e.g., `anthropic/claude-sonnet-4-20250514`)
4. **Fallback Strategy**: Falls back to cached data if API is unavailable
5. **Offline Mode**: Can work entirely from cache without internet

### Comparison: ccusage (TypeScript) vs Rails Implementation

| **Feature** | **ccusage Implementation** | **Rails Implementation** |
|------------|---------------------------|-------------------------|
| **Fetch Method** | Native `fetch()` API | `HTTP` gem |
| **Caching** | In-memory Map with Disposable pattern | Rails.cache with 1-hour expiry |
| **Offline Mode** | Bundled pricing data at build time | Uses Rails cache as fallback |
| **Validation** | Valibot schema validation | Basic hash validation |
| **Provider Prefixes** | Configurable array | Fixed PROVIDER_PREFIXES constant |
| **Error Handling** | Result monad pattern (@praha/byethrow) | Standard Ruby rescue |
| **Logging** | Custom logger interface | Rails.logger |

**ccusage fetch code (TypeScript):**
```typescript
// packages/internal/src/pricing.ts
const response = await fetch(LITELLM_PRICING_URL);
const data = await response.json();
const pricing = new Map<string, LiteLLMModelPricing>();

for (const [modelName, modelData] of Object.entries(data)) {
  const parsed = v.safeParse(liteLLMModelPricingSchema, modelData);
  if (parsed.success) {
    pricing.set(modelName, parsed.output);
  }
}
```

**Rails equivalent:**
```ruby
# app/services/claude_usage/litellm_pricing_fetcher.rb
response = HTTP.get(LITELLM_PRICING_URL)
raw_data = response.parse
pricing = {}

raw_data.each do |model_name, model_data|
  next unless model_data.is_a?(Hash)
  pricing[model_name] = parse_pricing_data(model_data)
end
```

---

## Table of Contents

1. [Understanding the Data Location](#understanding-the-data-location)
2. [Rails Service Structure](#rails-service-structure)
3. [Implementation](#implementation)
4. [Controller & Routes](#controller--routes)
5. [View Implementation](#view-implementation)
6. [Configuration](#configuration)
7. [API Endpoint (Optional)](#api-endpoint-optional)
8. [Testing](#testing)
9. [Key Differences from ccusage](#key-differences-from-ccusage)

---

## Understanding the Data Location

Claude Code stores usage data at:
```
~/.config/claude/projects/{your-rails-project-name}/{sessionId}.jsonl
```

or in older installations:
```
~/.claude/projects/{your-rails-project-name}/{sessionId}.jsonl
```

### JSONL File Format

Each line in the JSONL file contains:
```json
{
  "timestamp": "2025-12-19T10:30:00.000Z",
  "message": {
    "model": "claude-sonnet-4-20250514",
    "id": "msg_456",
    "usage": {
      "input_tokens": 1000,
      "output_tokens": 500,
      "cache_creation_input_tokens": 250,
      "cache_read_input_tokens": 100
    }
  },
  "costUSD": 0.0025,
  "requestId": "req_123"
}
```

---

## Rails Service Structure

Create the following directory structure:

```
app/
  services/
    claude_usage/
      file_reader.rb               # Read JSONL files
      litellm_pricing_fetcher.rb   # Fetch pricing from LiteLLM
      cost_calculator.rb           # Calculate costs from tokens
      usage_aggregator.rb          # Aggregate usage by date/session
```

---

## Implementation

### Step 1: Create File Reader Service

```ruby
# app/services/claude_usage/file_reader.rb
module ClaudeUsage
  class FileReader
    CLAUDE_PATHS = [
      File.expand_path("~/.config/claude/projects"),
      File.expand_path("~/.claude/projects")
    ].freeze

    def initialize(project_name:)
      @project_name = project_name
    end

    def read_usage_data
      entries = []
      processed_hashes = Set.new

      jsonl_files.each do |file|
        File.foreach(file) do |line|
          next if line.strip.empty?
          
          begin
            data = JSON.parse(line)
            
            # Deduplication using message ID + request ID
            # This prevents counting the same API call multiple times
            message_id = data.dig('message', 'id')
            request_id = data['requestId']
            
            if message_id && request_id
              unique_hash = "#{message_id}:#{request_id}"
              next if processed_hashes.include?(unique_hash)
              processed_hashes.add(unique_hash)
            end
            
            entries << parse_entry(data)
          rescue JSON::ParserError => e
            # Skip invalid JSON lines
            Rails.logger.debug "Skipping invalid JSON line: #{e.message}"
          end
        end
      end

      entries
    end

    private

    def jsonl_files
      files = []
      CLAUDE_PATHS.each do |base_path|
        next unless Dir.exist?(base_path)
        
        project_dir = File.join(base_path, @project_name)
        next unless Dir.exist?(project_dir)
        
        # Find all .jsonl files in the project directory
        files.concat(Dir.glob(File.join(project_dir, '**', '*.jsonl')))
      end
      files.sort_by { |f| File.mtime(f) } # Sort by modification time
    end

    def parse_entry(data)
      {
        timestamp: Time.parse(data['timestamp']),
        model: data.dig('message', 'model'),
        input_tokens: data.dig('message', 'usage', 'input_tokens') || 0,
        output_tokens: data.dig('message', 'usage', 'output_tokens') || 0,
        cache_creation_tokens: data.dig('message', 'usage', 'cache_creation_input_tokens') || 0,
        cache_read_tokens: data.dig('message', 'usage', 'cache_read_input_tokens') || 0,
        pre_calculated_cost: data['costUSD']
      }
    end
  end
end
```

### Step 2: Create LiteLLM Pricing Fetcher

```ruby
# app/services/claude_usage/litellm_pricing_fetcher.rb
module ClaudeUsage
  class LiteLLMPricingFetcher
    # LiteLLM's public pricing database
    LITELLM_PRICING_URL = 'https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json'.freeze
    
    # Cache pricing data for 1 hour to avoid repeated API calls
    CACHE_EXPIRY = 1.hour
    
    # Provider prefixes to try when looking up models
    PROVIDER_PREFIXES = [
      'anthropic/',
      'claude-3-5-',
      'claude-3-',
      'claude-',
      'openai/',
      'azure/',
      'openrouter/openai/'
    ].freeze

    def initialize(offline: false)
      @offline = offline
    end

    # Fetch and cache pricing data from LiteLLM
    def fetch_pricing_data
      cache_key = 'litellm_pricing_data'
      
      if @offline
        # In offline mode, use cached data only
        return Rails.cache.read(cache_key) || {}
      end

      Rails.cache.fetch(cache_key, expires_in: CACHE_EXPIRY) do
        begin
          response = HTTP.get(LITELLM_PRICING_URL)
          
          if response.status.success?
            parse_pricing_data(response.parse)
          else
            Rails.logger.error "Failed to fetch LiteLLM pricing: #{response.status}"
            {}
          end
        rescue StandardError => e
          Rails.logger.error "Error fetching LiteLLM pricing: #{e.message}"
          {}
        end
      end
    end

    # Get pricing for a specific model
    def get_model_pricing(model_name)
      pricing_data = fetch_pricing_data
      
      # Try direct match first
      return pricing_data[model_name] if pricing_data.key?(model_name)
      
      # Try with provider prefixes
      PROVIDER_PREFIXES.each do |prefix|
        candidate = "#{prefix}#{model_name}"
        return pricing_data[candidate] if pricing_data.key?(candidate)
      end
      
      # Try fuzzy match (case-insensitive contains)
      lower_model = model_name.downcase
      pricing_data.each do |key, value|
        comparison = key.downcase
        return value if comparison.include?(lower_model) || lower_model.include?(comparison)
      end
      
      nil
    end

    private

    def parse_pricing_data(raw_data)
      pricing = {}
      
      raw_data.each do |model_name, model_data|
        next unless model_data.is_a?(Hash)
        
        # Extract pricing fields
        pricing[model_name] = {
          input_cost_per_token: model_data['input_cost_per_token'],
          output_cost_per_token: model_data['output_cost_per_token'],
          cache_creation_input_token_cost: model_data['cache_creation_input_token_cost'],
          cache_read_input_token_cost: model_data['cache_read_input_token_cost'],
          # Tiered pricing for 1M context models (>200k tokens)
          input_cost_per_token_above_200k: model_data['input_cost_per_token_above_200k_tokens'],
          output_cost_per_token_above_200k: model_data['output_cost_per_token_above_200k_tokens'],
          cache_creation_cost_above_200k: model_data['cache_creation_input_token_cost_above_200k_tokens'],
          cache_read_cost_above_200k: model_data['cache_read_input_token_cost_above_200k_tokens'],
          max_input_tokens: model_data['max_input_tokens']
        }.compact
      end
      
      pricing
    end
  end
end
```

### Step 3: Create Cost Calculator Service

```ruby
# app/services/claude_usage/cost_calculator.rb
module ClaudeUsage
  class CostCalculator
    # Claude uses 200k token threshold for tiered pricing
    TIERED_THRESHOLD = 200_000

    def initialize
      @pricing_fetcher = LiteLLMPricingFetcher.new
    end

    def calculate_cost(entry)
      # Use pre-calculated cost if available (most accurate)
      return entry[:pre_calculated_cost] if entry[:pre_calculated_cost]

      # Otherwise calculate from tokens using LiteLLM pricing
      model_pricing = @pricing_fetcher.get_model_pricing(entry[:model])
      return 0 unless model_pricing

      # Calculate cost for each token type with tiered pricing
      calculate_tiered_cost(
        entry[:input_tokens],
        model_pricing[:input_cost_per_token],
        model_pricing[:input_cost_per_token_above_200k]
      ) +
      calculate_tiered_cost(
        entry[:output_tokens],
        model_pricing[:output_cost_per_token],
        model_pricing[:output_cost_per_token_above_200k]
      ) +
      calculate_tiered_cost(
        entry[:cache_creation_tokens],
        model_pricing[:cache_creation_input_token_cost],
        model_pricing[:cache_creation_cost_above_200k]
      ) +
      calculate_tiered_cost(
        entry[:cache_read_tokens],
        model_pricing[:cache_read_input_token_cost],
        model_pricing[:cache_read_cost_above_200k]
      )
    end

    private

    # Implements tiered pricing for 1M context window models
    # For Claude: first 200k tokens at base rate, tokens above at higher rate
    #
    # Example: 300k input tokens with base $3/M and tiered $6/M:
    # Cost = (200,000 × $3/M) + (100,000 × $6/M) = $0.60 + $0.60 = $1.20
    def calculate_tiered_cost(tokens, base_price, tiered_price)
      return 0 if tokens.nil? || tokens <= 0 || base_price.nil?

      if tokens > TIERED_THRESHOLD && tiered_price
        tokens_below = [tokens, TIERED_THRESHOLD].min
        tokens_above = [0, tokens - TIERED_THRESHOLD].max
        
        (tokens_below * base_price) + (tokens_above * tiered_price)
      else
        tokens * base_price
      end
    end
  end
end
```

### Step 4: Create Usage Aggregator Service

```ruby
# app/services/claude_usage/usage_aggregator.rb
module ClaudeUsage
  class UsageAggregator
    def initialize(project_name:)
      @project_name = project_name
      @file_reader = FileReader.new(project_name: project_name)
      @cost_calculator = CostCalculator.new
    end

    # Returns daily usage breakdown sorted by date (newest first)
    def daily_usage
      entries = @file_reader.read_usage_data
      
      # Group entries by date
      grouped = entries.group_by { |e| e[:timestamp].to_date }
      
      # Aggregate each day's usage
      grouped.map do |date, day_entries|
        {
          date: date,
          input_tokens: day_entries.sum { |e| e[:input_tokens] },
          output_tokens: day_entries.sum { |e| e[:output_tokens] },
          cache_creation_tokens: day_entries.sum { |e| e[:cache_creation_tokens] },
          cache_read_tokens: day_entries.sum { |e| e[:cache_read_tokens] },
          total_tokens: day_entries.sum do |e|
            e[:input_tokens] + e[:output_tokens] + 
            e[:cache_creation_tokens] + e[:cache_read_tokens]
          end,
          total_cost: day_entries.sum { |e| @cost_calculator.calculate_cost(e) },
          models_used: day_entries.map { |e| e[:model] }.compact.uniq,
          request_count: day_entries.size
        }
      end.sort_by { |d| d[:date] }.reverse
    end

    # Returns aggregate totals across all time
    def total_usage
      daily = daily_usage
      
      {
        total_input_tokens: daily.sum { |d| d[:input_tokens] },
        total_output_tokens: daily.sum { |d| d[:output_tokens] },
        total_cache_creation_tokens: daily.sum { |d| d[:cache_creation_tokens] },
        total_cache_read_tokens: daily.sum { |d| d[:cache_read_tokens] },
        total_tokens: daily.sum { |d| d[:total_tokens] },
        total_cost: daily.sum { |d| d[:total_cost] },
        total_requests: daily.sum { |d| d[:request_count] },
        models_used: daily.flat_map { |d| d[:models_used] }.uniq,
        date_range: {
          first: daily.last&.dig(:date),
          last: daily.first&.dig(:date)
        },
        days_active: daily.size
      }
    end

    # Returns monthly usage breakdown
    def monthly_usage
      daily = daily_usage
      
      # Group by year-month
      grouped = daily.group_by { |d| d[:date].strftime('%Y-%m') }
      
      grouped.map do |month, month_days|
        {
          month: month,
          input_tokens: month_days.sum { |d| d[:input_tokens] },
          output_tokens: month_days.sum { |d| d[:output_tokens] },
          cache_creation_tokens: month_days.sum { |d| d[:cache_creation_tokens] },
          cache_read_tokens: month_days.sum { |d| d[:cache_read_tokens] },
          total_tokens: month_days.sum { |d| d[:total_tokens] },
          total_cost: month_days.sum { |d| d[:total_cost] },
          models_used: month_days.flat_map { |d| d[:models_used] }.uniq,
          days_active: month_days.size
        }
      end.sort_by { |m| m[:month] }.reverse
    end
  end
end
```

---

## Controller & Routes

### Create Controller

```ruby
# app/controllers/claude_usage_controller.rb
class ClaudeUsageController < ApplicationController
  # Optional: Add authentication/authorization
  # before_action :authenticate_user!
  # before_action :authorize_admin!
  
  def index
    # Use your Rails project's directory name as it appears in Claude's projects folder
    # You can make this configurable via environment variable
    project_name = ENV.fetch('CLAUDE_PROJECT_NAME', Rails.root.basename.to_s)
    
    @aggregator = ClaudeUsage::UsageAggregator.new(project_name: project_name)
    @daily_usage = @aggregator.daily_usage
    @monthly_usage = @aggregator.monthly_usage
    @totals = @aggregator.total_usage
    
  rescue StandardError => e
    Rails.logger.error "Failed to load Claude usage: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    @error = e.message
    @daily_usage = []
    @monthly_usage = []
    @totals = {}
  end
end
```

### Add Route

```ruby
# config/routes.rb
Rails.application.routes.draw do
  # Add to your routes
  get 'claude-usage', to: 'claude_usage#index', as: :claude_usage
  
  # Or mount under admin/development namespace
  # namespace :admin do
  #   get 'claude-usage', to: 'claude_usage#index'
  # end
  
  # Or only in development
  # get 'claude-usage', to: 'claude_usage#index' if Rails.env.development?
end
```

---

## View Implementation

### Create View

```erb
<!-- app/views/claude_usage/index.html.erb -->
<!DOCTYPE html>
<html>
<head>
  <title>Claude Code Usage Report</title>
  <style>
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      max-width: 1200px;
      margin: 0 auto;
      padding: 20px;
      background: #f5f5f5;
    }
    h1 { color: #333; }
    .card {
      background: white;
      border-radius: 8px;
      padding: 20px;
      margin-bottom: 20px;
      box-shadow: 0 2px 4px rgba(0,0,0,0.1);
    }
    .card h3 {
      margin-top: 0;
      color: #555;
      border-bottom: 2px solid #f0f0f0;
      padding-bottom: 10px;
    }
    .stats-grid {
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
      gap: 15px;
      margin-top: 15px;
    }
    .stat-item {
      padding: 10px;
      background: #f9f9f9;
      border-radius: 4px;
    }
    .stat-item strong {
      display: block;
      color: #666;
      font-size: 0.9em;
      margin-bottom: 5px;
    }
    .stat-value {
      font-size: 1.5em;
      color: #333;
    }
    .cost { color: #16a34a; }
    table {
      width: 100%;
      border-collapse: collapse;
      margin-top: 15px;
    }
    th {
      background: #f5f5f5;
      padding: 12px;
      text-align: left;
      font-weight: 600;
      color: #555;
      border-bottom: 2px solid #e0e0e0;
    }
    td {
      padding: 10px 12px;
      border-bottom: 1px solid #f0f0f0;
    }
    tr:hover { background: #fafafa; }
    .error {
      background: #fee;
      border: 1px solid #fcc;
      padding: 15px;
      border-radius: 4px;
      color: #c33;
    }
    .badge {
      display: inline-block;
      padding: 3px 8px;
      background: #e0e0e0;
      border-radius: 3px;
      font-size: 0.85em;
      margin-right: 5px;
    }
  </style>
</head>
<body>
  <h1>🤖 Claude Code Usage Report</h1>
  
  <% if @error %>
    <div class="error">
      <strong>Error loading usage data:</strong><br>
      <%= @error %>
      <br><br>
      <small>
        Make sure Claude Code has been used in this project and the project name matches the folder in 
        <code>~/.config/claude/projects/</code>
      </small>
    </div>
  <% else %>
    <!-- Totals Card -->
    <div class="card">
      <h3>📊 Total Usage Summary</h3>
      <div class="stats-grid">
        <div class="stat-item">
          <strong>Total Cost</strong>
          <div class="stat-value cost">$<%= '%.4f' % @totals[:total_cost] %></div>
        </div>
        <div class="stat-item">
          <strong>Total Tokens</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_tokens]) %></div>
        </div>
        <div class="stat-item">
          <strong>Input Tokens</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_input_tokens]) %></div>
        </div>
        <div class="stat-item">
          <strong>Output Tokens</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_output_tokens]) %></div>
        </div>
        <div class="stat-item">
          <strong>Cache Creation</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_cache_creation_tokens]) %></div>
        </div>
        <div class="stat-item">
          <strong>Cache Read</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_cache_read_tokens]) %></div>
        </div>
        <div class="stat-item">
          <strong>Total Requests</strong>
          <div class="stat-value"><%= number_with_delimiter(@totals[:total_requests]) %></div>
        </div>
        <div class="stat-item">
          <strong>Days Active</strong>
          <div class="stat-value"><%= @totals[:days_active] %></div>
        </div>
      </div>
      
      <div style="margin-top: 20px;">
        <strong>Models Used:</strong><br>
        <% @totals[:models_used].each do |model| %>
          <span class="badge"><%= model %></span>
        <% end %>
      </div>
      
      <% if @totals[:date_range][:first] && @totals[:date_range][:last] %>
        <div style="margin-top: 15px; color: #666; font-size: 0.9em;">
          <strong>Period:</strong> 
          <%= @totals[:date_range][:first].strftime('%B %d, %Y') %> - 
          <%= @totals[:date_range][:last].strftime('%B %d, %Y') %>
        </div>
      <% end %>
    </div>

    <!-- Monthly Usage Card -->
    <% if @monthly_usage.any? %>
      <div class="card">
        <h3>📅 Monthly Breakdown</h3>
        <table>
          <thead>
            <tr>
              <th>Month</th>
              <th style="text-align: right;">Input</th>
              <th style="text-align: right;">Output</th>
              <th style="text-align: right;">Total Tokens</th>
              <th style="text-align: right;">Cost</th>
              <th style="text-align: right;">Days</th>
            </tr>
          </thead>
          <tbody>
            <% @monthly_usage.each do |month| %>
              <tr>
                <td><%= Date.strptime(month[:month], '%Y-%m').strftime('%B %Y') %></td>
                <td style="text-align: right;"><%= number_with_delimiter(month[:input_tokens]) %></td>
                <td style="text-align: right;"><%= number_with_delimiter(month[:output_tokens]) %></td>
                <td style="text-align: right;"><%= number_with_delimiter(month[:total_tokens]) %></td>
                <td style="text-align: right; color: #16a34a;">$<%= '%.4f' % month[:total_cost] %></td>
                <td style="text-align: right;"><%= month[:days_active] %></td>
              </tr>
            <% end %>
          </tbody>
        </table>
      </div>
    <% end %>

    <!-- Daily Usage Card -->
    <div class="card">
      <h3>📈 Daily Breakdown</h3>
      <table>
        <thead>
          <tr>
            <th>Date</th>
            <th style="text-align: right;">Input</th>
            <th style="text-align: right;">Output</th>
            <th style="text-align: right;">Cache Creation</th>
            <th style="text-align: right;">Cache Read</th>
            <th style="text-align: right;">Total Tokens</th>
            <th style="text-align: right;">Cost</th>
            <th style="text-align: right;">Requests</th>
          </tr>
        </thead>
        <tbody>
          <% @daily_usage.each do |day| %>
            <tr>
              <td><%= day[:date].strftime('%Y-%m-%d') %></td>
              <td style="text-align: right;"><%= number_with_delimiter(day[:input_tokens]) %></td>
              <td style="text-align: right;"><%= number_with_delimiter(day[:output_tokens]) %></td>
              <td style="text-align: right;"><%= number_with_delimiter(day[:cache_creation_tokens]) %></td>
              <td style="text-align: right;"><%= number_with_delimiter(day[:cache_read_tokens]) %></td>
              <td style="text-align: right;"><%= number_with_delimiter(day[:total_tokens]) %></td>
              <td style="text-align: right; color: #16a34a;">$<%= '%.4f' % day[:total_cost] %></td>
              <td style="text-align: right;"><%= day[:request_count] %></td>
            </tr>
          <% end %>
        </tbody>
      </table>
    </div>
  <% end %>
</body>
</html>
```

---
Dependencies

### Install Required Gems

Add to your `Gemfile`:

```ruby
# For making HTTP requests to LiteLLM pricing API
gem 'http'
```

Then run:
```bash
bundle install
```

---

## 
## Configuration

### Step 1: Find Your Project Name

On your development machine where you use Claude Code:

```bash
# Check what Claude Code named your project
ls ~/.config/claude/projects/
# or for older installations
ls ~/.claude/projects/

# The folder name is what you need to use as project_name
```

### Step 2: Set Environment Variable

```bash
# .env or .env.local
CLAUDE_PROJECT_NAME=your-rails-project-folder-name
```

### Step 3: Create Initializer (Optional)

```ruby
# config/initializers/claude_usage.rb
Rails.application.config.claude_project_name = ENV.fetch(
  'CLAUDE_PROJECT_NAME', 
  Rails.root.basename.to_s
)
```

Then in your controller:
```ruby
project_name = Rails.application.config.claude_project_name
```

---

## API Endpoint (Optional)

If you want to expose the data as JSON API:

```ruby
# app/controllers/api/claude_usage_controller.rb
module Api
  class ClaudeUsageController < ApplicationController
    # Skip CSRF for API endpoints if needed
    # skip_before_action :verify_authenticity_token
    
    def index
      project_name = params[:project] || ENV.fetch('CLAUDE_PROJECT_NAME', Rails.root.basename.to_s)
      aggregator = ClaudeUsage::UsageAggregator.new(project_name: project_name)
      
      render json: {
        daily: aggregator.daily_usage,
        monthly: aggregator.monthly_usage,
        totals: aggregator.total_usage
      }
    rescue StandardError => e
      render json: { error: e.message }, status: :internal_server_error
    end
  end
end
```

```ruby
# config/routes.rb
namespace :api do
  get 'claude-usage', to: 'claude_usage#index'
end
```

Then you can access it:
```bash
curl http://localhost:3000/api/claude-usage
```

---LiteLLM Pricing Fetcher

```ruby
# Test fetching pricing from LiteLLM
fetcher = ClaudeUsage::LiteLLMPricingFetcher.new
pricing_data = fetcher.fetch_pricing_data
puts "Loaded pricing for #{pricing_data.keys.count} models"

# Test getting pricing for a specific model
claude_pricing = fetcher.get_model_pricing('claude-sonnet-4-20250514')
puts "Claude Sonnet 4 pricing: #{claude_pricing.inspect}"
```

### Test 

## Testing

### Test in Rails Console

```ruby
# In rails console
reader = ClaudeUsage::FileReader.new(project_name: 'your-project-name')
entries = reader.read_usage_data
puts "Found #{entries.count} entries"
puts entries.first.inspect

aggregator = ClaudeUsage::UsageAggregator.new(project_name: 'your-project-name')
totals = aggregator.total_usage
puts "Total cost: $#{totals[:total_cost]}"
puts "Total tokens: #{totals[:total_tokens]}"
```

### Test Cost Calculation

```ruby
calculator = ClaudeUsage::CostCalculator.new

# Test with sample entry
entry = {
  model: 'claude-sonnet-4-20250514',
  input_tokens: 1000,
  output_tokens: 500,
  cache_creation_tokens: 250,
  cache_read_tokens: 100,
  pre_calculated_cost: nil
}

cost = calculator.calculate_cost(entry)
puts "Calculated cost: $#{cost}"
```

### Create RSpec Tests (Optional)

```ruby
# spec/services/claude_usage/file_reader_spec.rb
require 'rails_helper'

RSpec.describe ClaudeUsage::FileReader do
  describe '#read_usage_data' do
    it 'reads JSONL files and parses entries' do
      reader = described_class.new(project_name: 'test-project')
      entries = reader.read_usage_data
      
      expect(entries).to be_an(Array)
      # Add more specific assertions based on your test data
    end
  end
end
```

---

## Key Differences from ccusage

| **Feature** | **ccusage (TypeScript/Node.js)** | **Rails Implementation** |
|-------------|----------------------------------|--------------------------|
| **LiteLLM Integration** | ✅ Fetches from LiteLLM API | ✅ Fetches from LiteLLM API |
| **Pricing Cache** | In-memory Map with Disposable pattern | Rails.cache with 1-hour TTL |
| **Offline Mode** | Bundled pricing data (macro at build time) | Falls back to Rails cache |
| **File Processing** | Streams with Node.js `readline` | `File.foreach` line-by-line |
| **JSON Parsing** | Valibot schema validation | Basic Ruby hash validation |
| **Error Handling** | Result monad (@praha/byethrow) | Standard Ruby rescue blocks |
| **Deduplication** | Message ID + Request ID hashing | Same: Message ID + Request ID with Set |
| **Tiered Pricing** | ✅ 200k token threshold | ✅ Same implementation |
| **Cost Calculation** | Three modes: auto/calculate/display | Same logic, simpler interface |
| **Multi-project** | ✅ Supports multiple projects | Single project focus |
| **Interface** | CLI tool with subcommands | Web UI + optional JSON API |
| **Output Format** | Pretty tables + JSON + jq support | HTML view + JSON endpoint |
| **Packaging** | Distributed as NPM package | Rails service objects |
| **Model Matching** | Configurable provider prefixes | Fixed PROVIDER_PREFIXES |
| **Logging** | Custom logger with levels | Rails.logger |
| **Testing** | Vitest with in-source tests | RSpec (optional) |

### What's the Same ✅

- Both fetch pricing from LiteLLM's GitHub repository
- Both implement tiered pricing (200k token threshold)
- Both support cache creation/read tokens
- Both deduplicate entries using message ID + request ID
- Both parse JSONL files line-by-line
- Both calculate costs using the same formula
- Both support offline mode (different implementations)

### What's Different ⚠️

**ccusage advantages:**
- Multi-project aggregation
- More flexible CLI interface
- Sophisticated error handling with Result monads
- Build-time bundled pricing for true offline use
- JSON querying with jq integration
- Extensive test coverage

**Rails implementation advantages:**
- Web UI for easy viewing
- Integration with existing Rails app
- ActiveRecord integration potential
- Can restrict access with authentication
- Familiar Rails patterns (cache, logger, etc.)
- No CLI installation needed

---

## Troubleshooting

### No data showing up?

1. **Check if Claude Code has created files:**
   ```bash
   ls -la ~/.config/claude/projects/YOUR_PROJECT_NAME/
   ```

2. **Check project name matches:**
   The folder name in Claude's directory must match what you're using in the code

3. **Check file permissions:**
   Make sure Rails can read the Claude directories

4. **Enable debug logging:**
   ```ruby
   # In the file_reader.rb
   Rails.logger.info "Looking in: #{jsonl_files.inspect}"
   Rails.logger.info "Found #{entries.count} entries"
   ```

### Cost calculation seems wrong?

1. **Check if using pre-calculated costs:**
   The JSONL files may have `costUSD` field which is preferred

2. **Verify LiteLLM pricing data:**
   ```ruby
   # Check what pricing LiteLLM has for your model
   fetcher = ClaudeUsage::LiteLLMPricingFetcher.new
   pricing = fetcher.get_model_pricing('claude-sonnet-4-20250514')
   puts pricing.inspect
   ```

3. **Check for model name variations:**
   LiteLLM tries multiple prefixes automatically. Check logs to see which model name matched

4. **Clear pricing cache if outdated:**
   ```ruby
   Rails.cache.delete('litellm_pricing_data')
   ```

### Performance issues with large files?

If you have very large JSONL files (unlikely for typical use):

```ruby
# Use streaming approach in file_reader.rb
File.open(file, 'r') do |f|
  f.each_line.lazy.each do |line|
    # Process line
  end
end
```

---

## Advanced Features

### 1. Caching Results

For better performance, cache the usage results:

```ruby
# app/services/claude_usage/usage_aggregator.rb
def total_usage
  Rails.cache.fetch("claude_usage/#{@project_name}/totals", expires_in: 5.minutes) do
    calculate_total_usage
  end
end

private

def calculate_total_usage
  # Original logic here
end
```

### 2. Offline Mode

Use offline mode when you don't want to hit the LiteLLM API:

```ruby
# Initialize with offline mode
calculator = ClaudeUsage::CostCalculator.new
calculator.instance_variable_get(:@pricing_fetcher).instance_variable_set(:@offline, true)

# Or create a dedicated offline fetcher
fetcher = ClaudeUsage::LiteLLMPricingFetcher.new(offline: true)
```

### 3. Custom Pricing Override

If you need to override specific model pricing:

```ruby
# app/services/claude_usage/litellm_pricing_fetcher.rb
# Add this method to the class:

CUSTOM_PRICING_OVERRIDES = {
  'claude-sonnet-4-20250514' => {
    input_cost_per_token: 3.0e-6,
    output_cost_per_token: 15.0e-6
    # ... other pricing fields
  }
}.freeze

def get_model_pricing(model_name)
  # Check custom overrides first
  return CUSTOM_PRICING_OVERRIDES[model_name] if CUSTOM_PRICING_OVERRIDES.key?(model_name)
  
  # Then fall back to LiteLLM
  # ... existing logic
end
```

### 4. Pricing Update Notifications

Get notified when LiteLLM pricing changes:

```ruby
# app/jobs/pricing_update_check_job.rb
class PricingUpdateCheckJob < ApplicationJob
  def perform
    fetcher = ClaudeUsage::LiteLLMPricingFetcher.new
    
    # Clear cache to force fresh fetch
    Rails.cache.delete('litellm_pricing_data')
    
    new_pricing = fetcher.fetch_pricing_data
    
    # Compare with previous pricing and notify if changed
    # Store in database or send alerts as needed
  end
end

# Schedule this job to run daily
# config/initializers/pricing_update_check.rb
Rails.application.config.after_initialize do
  if defined?(Sidekiq)
    # Run daily at midnight
    Sidekiq::Cron::Job.create(
      name: 'Pricing Update Check',
      cron: '0 0 * * *',
      class: 'PricingUpdateCheckJob'
    )
  end

### Cost calculation seems wrong?

1. **Check if using pre-calculated costs:**
   The JSONL files may have `costUSD` field which is preferred

2. **Verify model pricing:**
   Update `PRICING` hash in `cost_calculator.rb` with latest prices

3. **Check for model name variations:**
   Add aliases in the `PRICING` hash if Claude uses different model names

### Performance issues with large files?

If you have very large JSONL files (unlikely for typical use):

```ruby
# Use streaming approach in file_reader.rb
File.open(file, 'r') do |f|
  f.each_line.lazy.each do |line|
    # Process line
  end
end
```

---

## Advanced: Caching

For better performance, cache the results:

```ruby
# app/services/claude_usage/usage_aggregator.rb
def total_usage
  Rails.cache.fetch("claude_usage/#{@project_name}/totals", expires_in: 5.minutes) do
    calculate_total_usage
  end
end

private

def calculate_total_usage
  # Original logic here
end
```

---

## Security Considerations

1. **Restrict Access:** Only show to authenticated admins in production
2. **API Authentication:** Add API tokens if exposing JSON endpoint
3. **File Path Validation:** The implementation only reads from known Claude directories
4. **Environment Variables:** Use environment variables for sensitive config

```ruby
# In controller
before_action :authenticate_user!
before_action :require_admin!

def require_admin!
  redirect_to root_path unless current_user.admin?
end
```

---

## Summary

You now have a complete Rails integration that:

1. ✅ Reads Claude Code JSONL log files
2. ✅ Parses token usage data
3. ✅ Calculates costs (with tiered pricing)
4. ✅ Aggregates by day and month
5. ✅ Displays in web interface
6. ✅ Optionally exposes JSON API
7. ✅ Handles deduplication
8. ✅ Supports both old and new Claude paths

Access your usage report at: `http://localhost:3000/claude-usage` 🎉
