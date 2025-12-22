# frozen_string_literal: true

module ClaudeUsage
  class UsageAggregator
    def initialize(project_name: nil)
      @project_name = project_name || ClaudeUsage.configuration.resolved_project_name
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
        total_cost: daily.sum { |d| d[:cost] },
        models_used: daily.flat_map { |d| d[:models_used] }.uniq,
        first_usage: daily.last&.dig(:date),
        last_usage: daily.first&.dig(:date),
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
          e[:input_tokens] + e[:output_tokens] + e[:cache_creation_tokens] + e[:cache_read_tokens]
        end,
        cost: entries.sum { |e| @cost_calculator.calculate_cost(e) },
        models_used: entries.map { |e| e[:model] }.compact.uniq,
        request_count: entries.size
      }
    end
  end
end
