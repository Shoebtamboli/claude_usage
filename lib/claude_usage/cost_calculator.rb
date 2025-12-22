# frozen_string_literal: true

module ClaudeUsage
  class CostCalculator
    TIERED_THRESHOLD = 200_000

    def initialize
      @pricing_fetcher = LiteLLMPricingFetcher.new
    end

    def calculate_cost(entry)
      return entry[:pre_calculated_cost] if entry[:pre_calculated_cost]

      # Skip if no model information
      return 0 if entry[:model].nil? || entry[:model].empty?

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
