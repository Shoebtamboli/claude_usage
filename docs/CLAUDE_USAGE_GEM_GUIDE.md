# Building the claude_usage Ruby Gem

A comprehensive guide to creating a Ruby gem for tracking Claude Code usage and costs in Rails applications.

---

## Table of Contents

1. [Why Create a Gem?](#why-create-a-gem)
2. [Gem Overview](#gem-overview)
3. [Prerequisites](#prerequisites)
4. [Step-by-Step Gem Creation](#step-by-step-gem-creation)
5. [Gem Structure](#gem-structure)
6. [Core Implementation](#core-implementation)
7. [Rails Integration](#rails-integration)
8. [Testing the Gem](#testing-the-gem)
9. [Publishing to RubyGems](#publishing-to-rubygems)
10. [Usage Documentation](#usage-documentation)

---

## Why Create a Gem?

### Benefits

- ✅ **Simple Installation**: `gem 'claude_usage'` in Gemfile
- ✅ **Per-Project Tracking**: Each Rails app tracks its own usage automatically
- ✅ **Zero Configuration**: Works out of the box with sensible defaults
- ✅ **Rails Integration**: Generators, routes, and rake tasks included
- ✅ **Version Management**: Easy updates via `bundle update`
- ✅ **Community Contribution**: Others can use and improve it
- ✅ **Professional Packaging**: Proper Ruby gem standards

### Gem Features

The gem will provide:
- Service objects for reading JSONL files
- LiteLLM pricing integration
- Cost calculation with tiered pricing
- Rails controllers and views (mountable engine)
- Rake tasks for CLI usage
- Generators for configuration
- API endpoints (optional)

---

## Gem Overview

**Gem Name**: `claude_usage`  
**Purpose**: Track Claude Code token usage and costs in Rails applications  
**Type**: Rails Engine (for views/routes) + Service Objects  
**Dependencies**: 
- `http` (for LiteLLM API)
- `rails` (>= 6.0)

---

## Prerequisites

### Development Environment

```bash
# Install bundler if not already installed
gem install bundler

# Install bundler-gem for gem scaffolding
gem install bundler-gem
```

### Knowledge Required

- Ruby gem structure
- Rails engines
- RSpec for testing
- Git and GitHub

---

## Step-by-Step Gem Creation

### Step 1: Create Gem Skeleton

```bash
# Create the gem structure
bundle gem claude_usage --test=rspec --ci=github --mit

cd claude_usage
```

This creates:
```
claude_usage/
├── lib/
│   ├── claude_usage/
│   │   └── version.rb
│   └── claude_usage.rb
├── spec/
├── Gemfile
├── claude_usage.gemspec
├── README.md
├── LICENSE.txt
└── .github/
```

### Step 2: Update Gemspec

Edit `claude_usage.gemspec`:

```ruby
# frozen_string_literal: true

require_relative "lib/claude_usage/version"

Gem::Specification.new do |spec|
  spec.name = "claude_usage"
  spec.version = ClaudeUsage::VERSION
  spec.authors = ["Your Name"]
  spec.email = ["your.email@example.com"]

  spec.summary = "Track Claude Code token usage and costs in Rails applications"
  spec.description = "A Rails engine for monitoring Claude Code usage, calculating costs using LiteLLM pricing, and displaying usage analytics in your Rails app"
  spec.homepage = "https://github.com/yourusername/claude_usage"
  spec.license = "MIT"
  spec.required_ruby_version = ">= 3.0.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"

  # Specify which files should be added to the gem when it is released.
  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").reject do |f|
      (File.expand_path(f) == __FILE__) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git .circleci appveyor Gemfile])
    end
  end

  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  # Runtime dependencies
  spec.add_dependency "http", "~> 5.0"
  spec.add_dependency "rails", ">= 6.0"

  # Development dependencies
  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rspec-rails", "~> 6.0"
  spec.add_development_dependency "webmock", "~> 3.0"
end
```

### Step 3: Set Up as Rails Engine

Create `lib/claude_usage/engine.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  class Engine < ::Rails::Engine
    isolate_namespace ClaudeUsage

    config.generators do |g|
      g.test_framework :rspec
    end

    # Auto-mount routes in host app
    initializer "claude_usage.routes" do |app|
      app.routes.append do
        mount ClaudeUsage::Engine => "/claude-usage", as: :claude_usage_engine
      end
    end

    # Add view paths
    initializer "claude_usage.assets" do |app|
      app.config.assets.paths << root.join("app/assets")
    end
  end
end
```

Update `lib/claude_usage.rb`:

```ruby
# frozen_string_literal: true

require_relative "claude_usage/version"
require_relative "claude_usage/engine"

module ClaudeUsage
  class Error < StandardError; end

  # Configuration
  class Configuration
    attr_accessor :project_name, :claude_paths, :cache_expiry, :offline_mode

    def initialize
      @project_name = nil # Will default to Rails.root.basename
      @claude_paths = nil # Will use defaults if not set
      @cache_expiry = 1.hour
      @offline_mode = false
    end
  end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end

# Load service objects
require_relative "claude_usage/file_reader"
require_relative "claude_usage/litellm_pricing_fetcher"
require_relative "claude_usage/cost_calculator"
require_relative "claude_usage/usage_aggregator"
```

---

## Gem Structure

### Final Directory Structure

```
claude_usage/
├── app/
│   ├── controllers/
│   │   └── claude_usage/
│   │       ├── application_controller.rb
│   │       └── usage_controller.rb
│   ├── views/
│   │   └── claude_usage/
│   │       └── usage/
│   │           └── index.html.erb
│   └── assets/
│       └── stylesheets/
│           └── claude_usage/
│               └── application.css
├── config/
│   └── routes.rb
├── lib/
│   ├── claude_usage/
│   │   ├── version.rb
│   │   ├── engine.rb
│   │   ├── configuration.rb
│   │   ├── file_reader.rb
│   │   ├── litellm_pricing_fetcher.rb
│   │   ├── cost_calculator.rb
│   │   └── usage_aggregator.rb
│   ├── generators/
│   │   └── claude_usage/
│   │       ├── install_generator.rb
│   │       └── templates/
│   │           └── initializer.rb
│   ├── tasks/
│   │   └── claude_usage_tasks.rake
│   └── claude_usage.rb
├── spec/
├── Gemfile
├── claude_usage.gemspec
└── README.md
```

---

## Core Implementation

### Step 4: Implement Service Objects

#### File Reader

Create `lib/claude_usage/file_reader.rb`:

```ruby
# frozen_string_literal: true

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

            # Deduplication
            message_id = data.dig('message', 'id')
            request_id = data['requestId']

            if message_id && request_id
              unique_hash = "#{message_id}:#{request_id}"
              next if processed_hashes.include?(unique_hash)
              processed_hashes.add(unique_hash)
            end

            entries << parse_entry(data)
          rescue JSON::ParserError => e
            Rails.logger.debug "Skipping invalid JSON line: #{e.message}"
          end
        end
      end

      entries
    end

    private

    def claude_paths
      ClaudeUsage.configuration.claude_paths || CLAUDE_PATHS
    end

    def jsonl_files
      files = []
      claude_paths.each do |base_path|
        next unless Dir.exist?(base_path)

        project_dir = File.join(base_path, @project_name)
        next unless Dir.exist?(project_dir)

        files.concat(Dir.glob(File.join(project_dir, '**', '*.jsonl')))
      end
      files.sort_by { |f| File.mtime(f) }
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

#### LiteLLM Pricing Fetcher

Create `lib/claude_usage/litellm_pricing_fetcher.rb`:

```ruby
# frozen_string_literal: true

require 'http'

module ClaudeUsage
  class LiteLLMPricingFetcher
    LITELLM_PRICING_URL = 'https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json'

    PROVIDER_PREFIXES = [
      'anthropic/',
      'claude-3-5-',
      'claude-3-',
      'claude-',
      'openai/',
      'azure/',
      'openrouter/openai/'
    ].freeze

    def initialize(offline: nil)
      @offline = offline.nil? ? ClaudeUsage.configuration.offline_mode : offline
    end

    def fetch_pricing_data
      cache_key = 'claude_usage/litellm_pricing_data'
      cache_expiry = ClaudeUsage.configuration.cache_expiry

      if @offline
        return Rails.cache.read(cache_key) || {}
      end

      Rails.cache.fetch(cache_key, expires_in: cache_expiry) do
        fetch_from_litellm
      end
    end

    def get_model_pricing(model_name)
      pricing_data = fetch_pricing_data

      # Direct match
      return pricing_data[model_name] if pricing_data.key?(model_name)

      # Try provider prefixes
      PROVIDER_PREFIXES.each do |prefix|
        candidate = "#{prefix}#{model_name}"
        return pricing_data[candidate] if pricing_data.key?(candidate)
      end

      # Fuzzy match
      lower_model = model_name.downcase
      pricing_data.each do |key, value|
        comparison = key.downcase
        return value if comparison.include?(lower_model) || lower_model.include?(comparison)
      end

      nil
    end

    private

    def fetch_from_litellm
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

    def parse_pricing_data(raw_data)
      pricing = {}

      raw_data.each do |model_name, model_data|
        next unless model_data.is_a?(Hash)

        pricing[model_name] = {
          input_cost_per_token: model_data['input_cost_per_token'],
          output_cost_per_token: model_data['output_cost_per_token'],
          cache_creation_input_token_cost: model_data['cache_creation_input_token_cost'],
          cache_read_input_token_cost: model_data['cache_read_input_token_cost'],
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

#### Cost Calculator

Create `lib/claude_usage/cost_calculator.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  class CostCalculator
    TIERED_THRESHOLD = 200_000

    def initialize
      @pricing_fetcher = LiteLLMPricingFetcher.new
    end

    def calculate_cost(entry)
      return entry[:pre_calculated_cost] if entry[:pre_calculated_cost]

      model_pricing = @pricing_fetcher.get_model_pricing(entry[:model])
      return 0 unless model_pricing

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

#### Usage Aggregator

Create `lib/claude_usage/usage_aggregator.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  class UsageAggregator
    def initialize(project_name: nil)
      @project_name = project_name || 
                      ClaudeUsage.configuration.project_name || 
                      Rails.root.basename.to_s
      @file_reader = FileReader.new(project_name: @project_name)
      @cost_calculator = CostCalculator.new
    end

    def daily_usage
      entries = @file_reader.read_usage_data
      grouped = entries.group_by { |e| e[:timestamp].to_date }

      grouped.map do |date, day_entries|
        aggregate_entries(date, day_entries)
      end.sort_by { |d| d[:date] }.reverse
    end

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

    private

    def aggregate_entries(date, entries)
      {
        date: date,
        input_tokens: entries.sum { |e| e[:input_tokens] },
        output_tokens: entries.sum { |e| e[:output_tokens] },
        cache_creation_tokens: entries.sum { |e| e[:cache_creation_tokens] },
        cache_read_tokens: entries.sum { |e| e[:cache_read_tokens] },
        total_tokens: entries.sum do |e|
          e[:input_tokens] + e[:output_tokens] +
          e[:cache_creation_tokens] + e[:cache_read_tokens]
        end,
        total_cost: entries.sum { |e| @cost_calculator.calculate_cost(e) },
        models_used: entries.map { |e| e[:model] }.compact.uniq,
        request_count: entries.size
      }
    end
  end
end
```

---

## Rails Integration

### Step 5: Create Controllers

Create `app/controllers/claude_usage/application_controller.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  class ApplicationController < ActionController::Base
    protect_from_forgery with: :exception
    
    # Optional: Add authentication
    # before_action :authenticate_user!
    # before_action :authorize_admin!
  end
end
```

Create `app/controllers/claude_usage/usage_controller.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  class UsageController < ApplicationController
    def index
      @aggregator = UsageAggregator.new
      @daily_usage = @aggregator.daily_usage
      @totals = @aggregator.total_usage
    rescue StandardError => e
      Rails.logger.error "Failed to load Claude usage: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      @error = e.message
      @daily_usage = []
      @totals = {}
    end

    def show_json
      aggregator = UsageAggregator.new
      render json: {
        daily: aggregator.daily_usage,
        totals: aggregator.total_usage
      }
    rescue StandardError => e
      render json: { error: e.message }, status: :internal_server_error
    end
  end
end
```

### Step 6: Create Views

Create `app/views/claude_usage/usage/index.html.erb`:

```erb
<!DOCTYPE html>
<html>
<head>
  <title>Claude Code Usage Report</title>
  <%= stylesheet_link_tag "claude_usage/application" %>
  <style>
    /* Inline styles for simplicity - move to CSS file later */
    /* Copy styles from the Rails integration guide */
  </style>
</head>
<body>
  <h1>🤖 Claude Code Usage Report</h1>
  
  <% if @error %>
    <div class="error">
      <strong>Error:</strong> <%= @error %>
    </div>
  <% else %>
    <!-- Copy the view content from Rails integration guide -->
    <div class="card">
      <h3>📊 Total Usage Summary</h3>
      <!-- ... rest of the view ... -->
    </div>
  <% end %>
</body>
</html>
```

### Step 7: Configure Routes

Create `config/routes.rb`:

```ruby
# frozen_string_literal: true

ClaudeUsage::Engine.routes.draw do
  root to: "usage#index"
  get "json", to: "usage#show_json", as: :json
end
```

### Step 8: Create Generator

Create `lib/generators/claude_usage/install_generator.rb`:

```ruby
# frozen_string_literal: true

module ClaudeUsage
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Creates ClaudeUsage initializer for your application"

      def copy_initializer
        template "initializer.rb", "config/initializers/claude_usage.rb"
      end

      def show_readme
        readme "README" if behavior == :invoke
      end
    end
  end
end
```

Create `lib/generators/claude_usage/templates/initializer.rb`:

```ruby
# frozen_string_literal: true

ClaudeUsage.configure do |config|
  # Project name - defaults to Rails.root.basename
  # config.project_name = "my-rails-app"

  # Custom Claude paths (optional)
  # config.claude_paths = [
  #   File.expand_path("~/.config/claude/projects"),
  #   File.expand_path("~/.claude/projects")
  # ]

  # Pricing cache expiry (default: 1 hour)
  # config.cache_expiry = 1.hour

  # Offline mode (use cached pricing only)
  # config.offline_mode = false
end
```

Create `lib/generators/claude_usage/templates/README`:

```
===============================================================================

  ClaudeUsage has been installed!

  Configuration file: config/initializers/claude_usage.rb

  Routes mounted at: /claude-usage

  Visit http://localhost:3000/claude-usage to see your usage report.

  JSON API: http://localhost:3000/claude-usage/json

===============================================================================
```

### Step 9: Add Rake Tasks

Create `lib/tasks/claude_usage_tasks.rake`:

```ruby
# frozen_string_literal: true

namespace :claude_usage do
  desc "Show daily usage report"
  task daily: :environment do
    aggregator = ClaudeUsage::UsageAggregator.new
    daily_usage = aggregator.daily_usage

    puts "\n=== Claude Code Daily Usage ==="
    daily_usage.each do |day|
      puts "\nDate: #{day[:date]}"
      puts "  Input Tokens: #{day[:input_tokens]}"
      puts "  Output Tokens: #{day[:output_tokens]}"
      puts "  Total Cost: $#{format('%.4f', day[:total_cost])}"
    end
  end

  desc "Show total usage"
  task total: :environment do
    aggregator = ClaudeUsage::UsageAggregator.new
    totals = aggregator.total_usage

    puts "\n=== Claude Code Total Usage ==="
    puts "Total Cost: $#{format('%.4f', totals[:total_cost])}"
    puts "Total Tokens: #{totals[:total_tokens]}"
    puts "Total Requests: #{totals[:total_requests]}"
    puts "Days Active: #{totals[:days_active]}"
    puts "Models Used: #{totals[:models_used].join(', ')}"
  end

  desc "Clear pricing cache"
  task clear_cache: :environment do
    Rails.cache.delete('claude_usage/litellm_pricing_data')
    puts "Pricing cache cleared!"
  end
end
```

---

## Testing the Gem

### Step 10: Write Tests

Create `spec/spec_helper.rb`:

```ruby
# frozen_string_literal: true

require "claude_usage"
require "webmock/rspec"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
end
```

Create `spec/claude_usage/cost_calculator_spec.rb`:

```ruby
# frozen_string_literal: true

require "spec_helper"

RSpec.describe ClaudeUsage::CostCalculator do
  describe "#calculate_cost" do
    it "uses pre-calculated cost when available" do
      calculator = described_class.new
      entry = {
        pre_calculated_cost: 0.05,
        model: "claude-sonnet-4-20250514",
        input_tokens: 1000,
        output_tokens: 500
      }

      expect(calculator.calculate_cost(entry)).to eq(0.05)
    end

    # Add more tests
  end
end
```

### Step 11: Test Locally

```bash
# Install dependencies
bundle install

# Run tests
bundle exec rspec

# Build the gem
gem build claude_usage.gemspec

# Install locally
gem install ./claude_usage-0.1.0.gem

# Test in a Rails app
cd ../your-rails-app
echo "gem 'claude_usage', path: '../claude_usage'" >> Gemfile
bundle install
rails generate claude_usage:install
rails server
```

---

## Publishing to RubyGems

### Step 12: Prepare for Release

1. **Update Version**
   ```ruby
   # lib/claude_usage/version.rb
   module ClaudeUsage
     VERSION = "0.1.0"
   end
   ```

2. **Write CHANGELOG.md**
   ```markdown
   # Changelog

   ## [0.1.0] - 2025-12-19
   - Initial release
   - Daily usage tracking
   - LiteLLM pricing integration
   - Rails engine with views
   - Rake tasks
   ```

3. **Update README.md**
   ```markdown
   # ClaudeUsage

   Track Claude Code token usage and costs in your Rails application.

   ## Installation

   Add this line to your application's Gemfile:

   ```ruby
   gem 'claude_usage'
   ```

   ## Quick Start

   ```bash
   rails generate claude_usage:install
   rails server
   ```

   Visit http://localhost:3000/claude-usage
   ```

### Step 13: Publish to RubyGems

```bash
# Create RubyGems account at https://rubygems.org

# Get your API key
gem signin

# Build and push
gem build claude_usage.gemspec
gem push claude_usage-0.1.0.gem
```

---

## Usage Documentation

### Installation

```bash
# In your Rails app
bundle add claude_usage

# Generate initializer
rails generate claude_usage:install
```

### Configuration

```ruby
# config/initializers/claude_usage.rb
ClaudeUsage.configure do |config|
  config.project_name = "my-rails-app"
  config.cache_expiry = 1.hour
end
```

### Web Interface

Visit `http://localhost:3000/claude-usage`

### Rake Tasks

```bash
# Show daily usage
rake claude_usage:daily

# Show totals
rake claude_usage:total

# Clear cache
rake claude_usage:clear_cache
```

### Programmatic Access

```ruby
aggregator = ClaudeUsage::UsageAggregator.new
totals = aggregator.total_usage
daily = aggregator.daily_usage
```

### API Endpoint

```bash
curl http://localhost:3000/claude-usage/json
```

---

## Next Steps

### Version 0.2.0 Ideas

- [ ] Add authentication integration (Devise, etc.)
- [ ] Export to CSV/Excel
- [ ] Charting with Chart.js
- [ ] Weekly/monthly aggregation
- [ ] Cost alerts and notifications
- [ ] Multiple project support
- [ ] Historical trend analysis
- [ ] Budget tracking

### Contributing

```markdown
## Contributing

1. Fork it
2. Create your feature branch (`git checkout -b feature/amazing`)
3. Commit your changes (`git commit -am 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing`)
5. Create a Pull Request
```

---

## Conclusion

You now have a complete Ruby gem that:

✅ Tracks Claude Code usage per Rails project  
✅ Fetches pricing from LiteLLM  
✅ Provides web UI and JSON API  
✅ Includes rake tasks for CLI  
✅ Easy installation and configuration  
✅ Can be published to RubyGems  

**Start using:** `gem install claude_usage` in your Rails apps! 🎉
