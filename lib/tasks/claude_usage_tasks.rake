# frozen_string_literal: true

namespace :claude_usage do
  desc 'Show daily usage report'
  task daily: :environment do
    project_name = ClaudeUsage.configuration.resolved_project_name
    aggregator = ClaudeUsage::UsageAggregator.new
    daily_usage = aggregator.daily_usage

    puts "\n🤖 Claude Code - Daily Usage Report\n"
    puts '=' * 80
    puts "📁 Project: #{project_name}"
    puts '=' * 80

    if daily_usage.empty?
      puts "\n❌ No usage data found!"
      puts "\nTroubleshooting:"
      puts '  1. Run: rake claude_usage:show_project'
      puts '  2. Check that Claude Code has been used with this project'
      puts "  3. Verify project name matches Claude Code's folder name"
      puts "\n"
    else
      daily_usage.each do |day|
        puts "\n📅 #{day[:date].strftime('%Y-%m-%d')}"
        puts "   Input Tokens:        #{day[:input_tokens].to_s.rjust(10)}"
        puts "   Output Tokens:       #{day[:output_tokens].to_s.rjust(10)}"
        puts "   Cache Creation:      #{day[:cache_creation_tokens].to_s.rjust(10)}"
        puts "   Cache Read:          #{day[:cache_read_tokens].to_s.rjust(10)}"
        puts "   Total Tokens:        #{day[:total_tokens].to_s.rjust(10)}"
        puts "   Cost:                $#{format('%.4f', day[:cost]).rjust(9)}"
        puts "   Requests:            #{day[:request_count].to_s.rjust(10)}"
        puts "   Models:              #{day[:models_used].join(', ')}"
      end

      puts "\n#{'=' * 80}"
    end
  end

  desc 'Show total usage'
  task total: :environment do
    project_name = ClaudeUsage.configuration.resolved_project_name
    aggregator = ClaudeUsage::UsageAggregator.new
    totals = aggregator.total_usage

    puts "\n🤖 Claude Code - Total Usage Report\n"
    puts '=' * 80
    puts "📁 Project: #{project_name}"
    puts '=' * 80

    if totals[:days_active].zero?
      puts "\n❌ No usage data found!"
      puts "\nTroubleshooting:"
      puts '  1. Run: rake claude_usage:show_project'
      puts '  2. Check that Claude Code has been used with this project'
      puts "  3. Verify project name matches Claude Code's folder name"
      puts "\n"
    else
      puts "\n💰 Cost:                  $#{format('%.4f', totals[:total_cost])}"

      # Show warning if cost is 0 but tokens exist
      if totals[:total_cost].zero? && totals[:total_tokens].positive?
        puts '   ⚠️  Cost is $0 - model pricing may not be available'
        puts '   Run: rake claude_usage:debug_pricing'
      end

      puts "📊 Total Tokens:          #{totals[:total_tokens].to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
      puts "   - Input:               #{totals[:total_input_tokens].to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse}"
      puts "   - Output:              #{totals[:total_output_tokens].to_s.reverse.gsub(/(\d{3})(?=\d)/,
                                                                                       '\\1,').reverse}"
      puts "   - Cache Creation:      #{totals[:total_cache_creation_tokens].to_s.reverse.gsub(/(\d{3})(?=\d)/,
                                                                                               '\\1,').reverse}"
      puts "   - Cache Read:          #{totals[:total_cache_read_tokens].to_s.reverse.gsub(/(\d{3})(?=\d)/,
                                                                                           '\\1,').reverse}"
      puts "📅 Days Active:           #{totals[:days_active]}"
      puts "📅 First Usage:           #{totals[:first_usage]}"
      puts "📅 Last Usage:            #{totals[:last_usage]}"
      puts "🤖 Models Used:           #{totals[:models_used].join(', ')}"
      puts "\n#{'=' * 80}\n"
    end
  end

  desc 'Clear pricing cache'
  task clear_cache: :environment do
    Rails.cache.delete('claude_usage/litellm_pricing_data')
    puts '✅ Pricing cache cleared!'
  end

  desc 'Show project name being tracked'
  task show_project: :environment do
    manual_config = ClaudeUsage.configuration.project_name
    auto_detected = ClaudeUsage.configuration.resolved_project_name

    puts "\n📁 Project Detection:"
    puts "   Rails.root:      #{Rails.root}"

    if manual_config
      puts "   Manual config:   #{manual_config} (overriding auto-detection)"
      project_name = manual_config
    else
      puts "   Auto-detected:   #{auto_detected}"
      puts '   Status:          ✅ Automatic (no config needed)'
      project_name = auto_detected
    end

    claude_paths = ClaudeUsage.configuration.claude_paths || ClaudeUsage::FileReader::CLAUDE_PATHS
    puts "\n📂 Searching in directories:"
    found_any = false

    claude_paths.each do |path|
      if Dir.exist?(path)
        puts "   ✅ #{path} (exists)"

        # List all projects in this directory
        projects = Dir.glob(File.join(path, '*')).select { |f| File.directory?(f) }
        if projects.any?
          puts '      Available projects:'
          projects.each do |p|
            project_folder = File.basename(p)
            jsonl_count = Dir.glob(File.join(p, '**', '*.jsonl')).size
            marker = project_folder == project_name ? '👉' : '  '
            puts "      #{marker} #{project_folder} (#{jsonl_count} JSONL files)"
            found_any = true if project_folder == project_name && jsonl_count.positive?
          end
        else
          puts '      (no projects found)'
        end
      else
        puts "   ❌ #{path} (not found)"
      end
      puts ''
    end

    if found_any
      puts "\n✅ Found data for project '#{project_name}'!"
      puts '   Run: rake claude_usage:total'
    else
      puts "\n⚠️  No data found for project '#{project_name}'"
      puts "\n💡 Solutions:"
      puts '   1. If your project name differs, set it in config/initializers/claude_usage.rb:'
      puts '      ClaudeUsage.configure do |config|'
      puts "        config.project_name = 'actual-project-name'"
      puts '      end'
      puts "\n   2. Check available project names above (marked with 👉 when matching)"
      puts "\n   3. Ensure you've used Claude Code with this project\n"
    end
  end

  desc 'Debug pricing for current project models'
  task debug_pricing: :environment do
    puts "\n🔬 Debugging Model Pricing\n"
    puts '=' * 80

    ClaudeUsage.configuration.project_name || Rails.root.basename.to_s
    aggregator = ClaudeUsage::UsageAggregator.new
    totals = aggregator.total_usage

    if totals[:models_used].empty?
      puts '❌ No models found in usage data'
      puts "\n"
      next
    end

    puts "\n📋 Models in your usage data:"
    totals[:models_used].each { |model| puts "   - #{model}" }
    puts ''

    fetcher = ClaudeUsage::LiteLLMPricingFetcher.new

    # First, let's check if we can fetch pricing at all
    puts '🔍 Testing pricing fetch...'
    pricing_data = fetcher.fetch_pricing_data

    if pricing_data.empty?
      puts '❌ Failed to fetch pricing data from LiteLLM!'
      puts '   This might be a network issue or the API is down.'
      puts '   Check your internet connection and try again.'
      puts "\n"
      next
    else
      puts "✅ Successfully fetched pricing for #{pricing_data.keys.size} models"

      # Check if our specific models are in there
      test_models = ['claude-haiku-4-5-20251001', 'claude-sonnet-4-5-20250929']
      test_models.each do |test_model|
        if pricing_data.key?(test_model)
          puts "   ✅ #{test_model} found in database"
        else
          puts "   ❌ #{test_model} NOT in database"
        end
      end
    end
    puts ''

    totals[:models_used].each do |model|
      puts "\n🤖 Model: #{model}"
      puts "   #{'-' * 76}"

      # Skip synthetic models
      if model == '<synthetic>'
        puts '   ℹ️  System/internal messages (not billable)'
        next
      end

      pricing, debug_info = fetcher.get_model_pricing(model, debug: true)

      if pricing
        puts '   ✅ Pricing found!'
        puts "   Input:          $#{pricing['input_cost_per_token'] || pricing[:input_cost_per_token]} per token"
        puts "   Output:         $#{pricing['output_cost_per_token'] || pricing[:output_cost_per_token]} per token"
        cache_creation = pricing['cache_creation_input_token_cost'] ||
                         pricing[:cache_creation_input_token_cost] || 'N/A'
        puts "   Cache Creation: $#{cache_creation} per token"
        cache_read = pricing['cache_read_input_token_cost'] ||
                     pricing[:cache_read_input_token_cost] || 'N/A'
        puts "   Cache Read:     $#{cache_read} per token"

        # Show how it was found
        if debug_info[:fuzzy_match]
          puts "   (Found via fuzzy match: #{debug_info[:fuzzy_match]})"
        elsif debug_info[:fallbacks]&.any? { |f| f[:found] }
          found = debug_info[:fallbacks].find { |f| f[:found] }
          puts "   (Found via fallback: #{found[:candidate]})"
        end
      else
        puts '   ❌ No pricing found!'
        puts '   This model will contribute $0 to cost calculations'
        puts ''
        puts '   Debugging info:'
        puts "   - Original model name: #{model}"

        if debug_info[:tried].any?
          puts '   - Provider prefixes tried:'
          debug_info[:tried].each do |attempt|
            puts "     * #{attempt[:candidate]}"
          end
        end

        if debug_info[:fallbacks].any?
          puts '   - Fallback models tried:'
          debug_info[:fallbacks].each do |attempt|
            puts "     * #{attempt[:candidate]}"
          end
        end

        puts ''
        puts '   💡 Possible solutions:'
        puts '   1. Model may be too new for LiteLLM pricing database'
        puts '   2. Model name format may differ (check LiteLLM docs)'
        puts '   3. Clear cache and retry: rake claude_usage:clear_cache'
        puts '   4. Check LiteLLM database:'
        puts '      https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json'
      end
    end

    puts "\n#{'=' * 80}\n"
  end

  desc 'Test LiteLLM pricing fetch'
  task test_fetch: :environment do
    puts "\n🧪 Testing LiteLLM Pricing Fetch\n"
    puts '=' * 80
    puts ''

    fetcher = ClaudeUsage::LiteLLMPricingFetcher.new

    puts 'Fetching pricing data...'
    pricing_data = fetcher.fetch_pricing_data

    if pricing_data.empty?
      puts '❌ FAILED - No pricing data received'
      puts ''
      puts 'Possible causes:'
      puts '  1. Network connectivity issue'
      puts '  2. LiteLLM API is down'
      puts '  3. HTTP gem not working correctly'
      puts ''
      puts 'Try:'
      puts "  curl #{ClaudeUsage::LiteLLMPricingFetcher::LITELLM_PRICING_URL}"
      puts ''
    else
      puts "✅ SUCCESS - Fetched #{pricing_data.keys.size} models"
      puts ''

      # Test specific models
      test_models = {
        'claude-haiku-4-5-20251001' => 'Claude 4.5 Haiku',
        'claude-sonnet-4-5-20250929' => 'Claude 4.5 Sonnet',
        'claude-3-5-haiku-20241022' => 'Claude 3.5 Haiku',
        'claude-3-5-sonnet-20241022' => 'Claude 3.5 Sonnet'
      }

      puts 'Testing specific models:'
      test_models.each do |model_key, model_name|
        if pricing_data.key?(model_key)
          pricing = pricing_data[model_key]
          puts "  ✅ #{model_name} (#{model_key})"
          puts "     Input: $#{pricing[:input_cost_per_token]}"
          puts "     Output: $#{pricing[:output_cost_per_token]}"
        else
          puts "  ❌ #{model_name} (#{model_key}) - NOT FOUND"
        end
      end
      puts ''

      # Show sample of available models
      puts 'Sample of available models:'
      pricing_data.keys.select { |k| k.include?('claude') }.first(10).each do |key|
        puts "  - #{key}"
      end
    end

    puts "\n#{'=' * 80}\n"
  end
end
