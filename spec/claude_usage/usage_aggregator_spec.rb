# frozen_string_literal: true

RSpec.describe ClaudeUsage::UsageAggregator do
  let(:project_name) { 'test-project' }
  let(:aggregator) { described_class.new(project_name: project_name) }

  let(:mock_entries) do
    [
      {
        timestamp: Time.parse('2025-12-19 10:00:00 UTC'),
        model: 'claude-sonnet-4',
        input_tokens: 1000,
        output_tokens: 500,
        cache_creation_tokens: 100,
        cache_read_tokens: 200,
        pre_calculated_cost: 0.01
      },
      {
        timestamp: Time.parse('2025-12-19 14:00:00 UTC'),
        model: 'claude-sonnet-4',
        input_tokens: 2000,
        output_tokens: 1000,
        cache_creation_tokens: 0,
        cache_read_tokens: 0,
        pre_calculated_cost: 0.02
      },
      {
        timestamp: Time.parse('2025-12-18 10:00:00 UTC'),
        model: 'claude-haiku-4',
        input_tokens: 5000,
        output_tokens: 2500,
        cache_creation_tokens: 500,
        cache_read_tokens: 1000,
        pre_calculated_cost: 0.005
      }
    ]
  end

  before do
    allow_any_instance_of(ClaudeUsage::FileReader)
      .to receive(:read_usage_data).and_return(mock_entries)
  end

  describe '#initialize' do
    it 'uses provided project_name' do
      aggregator = described_class.new(project_name: 'custom-project')
      expect(aggregator.instance_variable_get(:@project_name)).to eq('custom-project')
    end

    it 'uses resolved_project_name from configuration when not provided' do
      allow(ClaudeUsage.configuration).to receive(:resolved_project_name).and_return('auto-detected')
      aggregator = described_class.new
      expect(aggregator.instance_variable_get(:@project_name)).to eq('auto-detected')
    end
  end

  describe '#daily_usage' do
    it 'groups entries by date' do
      result = aggregator.daily_usage

      expect(result.size).to eq(2)
      expect(result.map { |d| d[:date] }).to contain_exactly(
        Date.parse('2025-12-19'),
        Date.parse('2025-12-18')
      )
    end

    it 'sorts by date in descending order' do
      result = aggregator.daily_usage

      expect(result.first[:date]).to eq(Date.parse('2025-12-19'))
      expect(result.last[:date]).to eq(Date.parse('2025-12-18'))
    end

    it 'aggregates token counts correctly' do
      result = aggregator.daily_usage
      dec_19 = result.find { |d| d[:date] == Date.parse('2025-12-19') }

      expect(dec_19[:input_tokens]).to eq(3000)
      expect(dec_19[:output_tokens]).to eq(1500)
      expect(dec_19[:cache_creation_tokens]).to eq(100)
      expect(dec_19[:cache_read_tokens]).to eq(200)
      expect(dec_19[:total_tokens]).to eq(4800)
    end

    it 'calculates daily costs' do
      result = aggregator.daily_usage
      dec_19 = result.find { |d| d[:date] == Date.parse('2025-12-19') }

      expect(dec_19[:cost]).to eq(0.03)
    end

    it 'tracks models used per day' do
      result = aggregator.daily_usage
      dec_19 = result.find { |d| d[:date] == Date.parse('2025-12-19') }

      expect(dec_19[:models_used]).to eq(['claude-sonnet-4'])
    end

    it 'counts requests per day' do
      result = aggregator.daily_usage
      dec_19 = result.find { |d| d[:date] == Date.parse('2025-12-19') }

      expect(dec_19[:request_count]).to eq(2)
    end

    it 'handles multiple models on same day' do
      mixed_entries = mock_entries + [{
        timestamp: Time.parse('2025-12-19 16:00:00 UTC'),
        model: 'claude-haiku-4',
        input_tokens: 100,
        output_tokens: 50,
        cache_creation_tokens: 0,
        cache_read_tokens: 0,
        pre_calculated_cost: 0.001
      }]

      allow_any_instance_of(ClaudeUsage::FileReader)
        .to receive(:read_usage_data).and_return(mixed_entries)

      result = aggregator.daily_usage
      dec_19 = result.find { |d| d[:date] == Date.parse('2025-12-19') }

      expect(dec_19[:models_used]).to contain_exactly('claude-sonnet-4', 'claude-haiku-4')
    end

    it 'returns empty array when no data' do
      allow_any_instance_of(ClaudeUsage::FileReader)
        .to receive(:read_usage_data).and_return([])

      result = aggregator.daily_usage
      expect(result).to eq([])
    end
  end

  describe '#total_usage' do
    it 'sums all input tokens' do
      result = aggregator.total_usage
      expect(result[:total_input_tokens]).to eq(8000)
    end

    it 'sums all output tokens' do
      result = aggregator.total_usage
      expect(result[:total_output_tokens]).to eq(4000)
    end

    it 'sums all cache creation tokens' do
      result = aggregator.total_usage
      expect(result[:total_cache_creation_tokens]).to eq(600)
    end

    it 'sums all cache read tokens' do
      result = aggregator.total_usage
      expect(result[:total_cache_read_tokens]).to eq(1200)
    end

    it 'calculates total tokens' do
      result = aggregator.total_usage
      expect(result[:total_tokens]).to eq(13_800)
    end

    it 'sums total cost' do
      result = aggregator.total_usage
      expect(result[:total_cost]).to be_within(0.0001).of(0.035)
    end

    it 'lists all models used' do
      result = aggregator.total_usage
      expect(result[:models_used]).to contain_exactly('claude-sonnet-4', 'claude-haiku-4')
    end

    it 'tracks first usage date' do
      result = aggregator.total_usage
      expect(result[:first_usage]).to eq(Date.parse('2025-12-18'))
    end

    it 'tracks last usage date' do
      result = aggregator.total_usage
      expect(result[:last_usage]).to eq(Date.parse('2025-12-19'))
    end

    it 'counts days active' do
      result = aggregator.total_usage
      expect(result[:days_active]).to eq(2)
    end

    it 'returns zeros when no data' do
      allow_any_instance_of(ClaudeUsage::FileReader)
        .to receive(:read_usage_data).and_return([])

      result = aggregator.total_usage

      expect(result[:total_input_tokens]).to eq(0)
      expect(result[:total_cost]).to eq(0)
      expect(result[:days_active]).to eq(0)
      expect(result[:first_usage]).to be_nil
      expect(result[:last_usage]).to be_nil
    end
  end
end
