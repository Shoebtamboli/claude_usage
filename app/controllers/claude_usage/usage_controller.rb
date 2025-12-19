# frozen_string_literal: true

module ClaudeUsage
  class UsageController < ApplicationController
    def index
      @aggregator = UsageAggregator.new
      @daily_usage = @aggregator.daily_usage
      @totals = @aggregator.total_usage
      @error = nil
    rescue StandardError => e
      @error = e.message
      @daily_usage = []
      @totals = {}
    end

    def show_json
      aggregator = UsageAggregator.new
      data = {
        daily: aggregator.daily_usage,
        totals: aggregator.total_usage,
        timestamp: Time.current
      }
      render json: data
    rescue StandardError => e
      render json: { error: e.message }, status: :internal_server_error
    end
  end
end
