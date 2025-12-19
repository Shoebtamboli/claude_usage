# frozen_string_literal: true

require 'httparty'
require 'json'

module ClaudeUsage
  class LiteLLMPricingFetcher
    include HTTParty
    
    LITELLM_PRICING_URL = 'https://raw.githubusercontent.com/BerriAI/litellm/main/model_prices_and_context_window.json'

    PROVIDER_PREFIXES = [
      'anthropic/',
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

    def get_model_pricing(model_name, debug: false)
      return nil if model_name.nil? || model_name.empty?
      
      pricing_data = fetch_pricing_data
      debug_info = { tried: [], fallbacks: [] } if debug

      # Direct match (this should work for claude-haiku-4-5-20251001, claude-sonnet-4-5-20250929)
      if pricing_data.key?(model_name)
        debug_info[:tried] << { candidate: model_name, found: true } if debug
        return debug ? [pricing_data[model_name], debug_info] : pricing_data[model_name]
      end
      debug_info[:tried] << { candidate: model_name, found: false } if debug

      # Try with anthropic/ prefix
      anthropic_model = "anthropic/#{model_name}"
      debug_info[:tried] << { candidate: anthropic_model, found: false } if debug
      if pricing_data.key?(anthropic_model)
        debug_info[:tried].last[:found] = true if debug
        return debug ? [pricing_data[anthropic_model], debug_info] : pricing_data[anthropic_model]
      end

      # For fallbacks, only try if it's a known Claude 4.5 model that might not be in LiteLLM yet
      if model_name.include?('haiku-4-5')
        fallback_models = [
          'claude-3-5-haiku-20241022',
          'anthropic/claude-3-5-haiku-20241022',
          'claude-3-haiku-20240307',
          'anthropic/claude-3-haiku-20240307'
        ]
        fallback_models.each do |fallback|
          debug_info[:fallbacks] << { candidate: fallback, found: false } if debug
          if pricing_data.key?(fallback)
            debug_info[:fallbacks].last[:found] = true if debug
            return debug ? [pricing_data[fallback], debug_info] : pricing_data[fallback]
          end
        end
      elsif model_name.include?('sonnet-4-5')
        fallback_models = [
          'claude-sonnet-4-5-20250929',
          'claude-3-5-sonnet-20241022',
          'anthropic/claude-3-5-sonnet-20241022'
        ]
        fallback_models.each do |fallback|
          debug_info[:fallbacks] << { candidate: fallback, found: false } if debug
          if pricing_data.key?(fallback)
            debug_info[:fallbacks].last[:found] = true if debug
            return debug ? [pricing_data[fallback], debug_info] : pricing_data[fallback]
          end
        end
      end

      debug ? [nil, debug_info] : nil
    end

    private

    def fetch_from_litellm
      logger.info "Fetching pricing from LiteLLM..."
      
      # HTTParty configuration with configurable SSL verification
      # Note: verify_ssl defaults to false for macOS compatibility
      # Users can enable it via: config.verify_ssl = true
      options = {
        timeout: 30,
        verify: ClaudeUsage.configuration.verify_ssl
      }
      
      response = self.class.get(LITELLM_PRICING_URL, options)

      if response.success?
        # Manually parse JSON to ensure we get a hash
        raw_data = JSON.parse(response.body)
        parsed_data = parse_pricing_data(raw_data)
        logger.info "Successfully fetched pricing for #{parsed_data.keys.size} models"
        
        # Log if our specific models are found
        ['claude-haiku-4-5-20251001', 'claude-sonnet-4-5-20250929'].each do |model|
          if parsed_data.key?(model)
            logger.info "✅ Found pricing for #{model}"
          else
            logger.warn "❌ Missing pricing for #{model}"
          end
        end
        
        parsed_data
      else
        logger.error "Failed to fetch LiteLLM pricing: HTTP #{response.code}"
        {}
      end
    rescue StandardError => e
      logger.error "Error fetching LiteLLM pricing: #{e.class} - #{e.message}"
      logger.error e.backtrace.first(5).join("\n")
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

    def logger
      defined?(Rails) ? Rails.logger : Logger.new($stdout)
    end
  end
end
