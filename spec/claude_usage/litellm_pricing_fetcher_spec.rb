# frozen_string_literal: true

RSpec.describe ClaudeUsage::LiteLLMPricingFetcher do
  let(:fetcher) { described_class.new }

  describe '#initialize' do
    it 'uses configuration offline_mode by default' do
      ClaudeUsage.configuration.offline_mode = true
      fetcher = described_class.new
      expect(fetcher.instance_variable_get(:@offline)).to be true
    end

    it 'allows overriding offline mode' do
      ClaudeUsage.configuration.offline_mode = false
      fetcher = described_class.new(offline: true)
      expect(fetcher.instance_variable_get(:@offline)).to be true
    end
  end

  describe '#fetch_pricing_data' do
    let(:mock_pricing_data) do
      {
        'claude-sonnet-4' => {
          'input_cost_per_token' => 0.000003,
          'output_cost_per_token' => 0.000015
        }
      }
    end

    before do
      ClaudeUsage.configuration.offline_mode = false
      ClaudeUsage.configuration.cache_expiry = 3600
    end

    it 'fetches and caches pricing data' do
      allow_any_instance_of(described_class).to receive(:fetch_from_litellm).and_return(mock_pricing_data)

      result = fetcher.fetch_pricing_data

      expect(result).to eq(mock_pricing_data)
    end

    it 'returns cached data in offline mode' do
      Rails.cache.write('claude_usage/litellm_pricing_data', mock_pricing_data)

      offline_fetcher = described_class.new(offline: true)
      result = offline_fetcher.fetch_pricing_data

      expect(result).to eq(mock_pricing_data)
    end

    it 'returns empty hash if no cached data in offline mode' do
      Rails.cache.delete('claude_usage/litellm_pricing_data')

      offline_fetcher = described_class.new(offline: true)
      result = offline_fetcher.fetch_pricing_data

      expect(result).to eq({})
    end
  end

  describe '#get_model_pricing' do
    let(:pricing_data) do
      {
        'claude-sonnet-4' => {
          'input_cost_per_token' => 0.000003,
          'output_cost_per_token' => 0.000015
        },
        'anthropic/claude-haiku-4' => {
          'input_cost_per_token' => 0.000001,
          'output_cost_per_token' => 0.000005
        },
        'claude-3-5-haiku-20241022' => {
          'input_cost_per_token' => 0.000001,
          'output_cost_per_token' => 0.000005
        },
        'claude-3-5-sonnet-20241022' => {
          'input_cost_per_token' => 0.000003,
          'output_cost_per_token' => 0.000015
        }
      }
    end

    before do
      allow(fetcher).to receive(:fetch_pricing_data).and_return(pricing_data)
    end

    it 'returns nil for nil model name' do
      expect(fetcher.get_model_pricing(nil)).to be_nil
    end

    it 'returns nil for empty model name' do
      expect(fetcher.get_model_pricing('')).to be_nil
    end

    it 'returns pricing for direct match' do
      result = fetcher.get_model_pricing('claude-sonnet-4')
      expect(result['input_cost_per_token']).to eq(0.000003)
      expect(result['output_cost_per_token']).to eq(0.000015)
    end

    it 'tries anthropic/ prefix if direct match fails' do
      result = fetcher.get_model_pricing('claude-haiku-4')
      expect(result['input_cost_per_token']).to eq(0.000001)
    end

    it 'returns nil for unknown model without fallback' do
      result = fetcher.get_model_pricing('unknown-model')
      expect(result).to be_nil
    end

    context 'with haiku-4-5 fallback' do
      it 'falls back to claude-3-5-haiku for haiku-4-5 models' do
        result = fetcher.get_model_pricing('claude-haiku-4-5-20251001')
        expect(result).to eq(pricing_data['claude-3-5-haiku-20241022'])
      end
    end

    context 'with sonnet-4-5 fallback' do
      it 'falls back to claude-3-5-sonnet for sonnet-4-5 models' do
        result = fetcher.get_model_pricing('claude-sonnet-4-5-20250929')
        expect(result).to eq(pricing_data['claude-3-5-sonnet-20241022'])
      end
    end

    context 'with debug mode' do
      it 'returns debug information' do
        pricing, debug_info = fetcher.get_model_pricing('claude-sonnet-4', debug: true)

        expect(pricing).to eq(pricing_data['claude-sonnet-4'])
        expect(debug_info).to have_key(:tried)
        expect(debug_info[:tried].first[:candidate]).to eq('claude-sonnet-4')
        expect(debug_info[:tried].first[:found]).to be true
      end

      it 'shows fallback attempts in debug mode' do
        _, debug_info = fetcher.get_model_pricing('claude-haiku-4-5-new', debug: true)

        expect(debug_info).to have_key(:tried)
        expect(debug_info).to have_key(:fallbacks)
        expect(debug_info[:fallbacks]).not_to be_empty
      end
    end
  end
end
