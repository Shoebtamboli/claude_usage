# frozen_string_literal: true

module ClaudeUsage
  class UsageController < ApplicationController
    def index
      load_usage_data
      @error = nil
    rescue StandardError => e
      @error = sanitize_error_message(e)
      @daily_usage = []
      @totals = {}
      log_error(e)
    end

    def show_json
      load_usage_data
      data = {
        daily: @daily_usage,
        totals: @totals,
        timestamp: Time.current
      }
      render json: data
    rescue StandardError => e
      log_error(e)
      render json: { error: sanitize_error_message(e) }, status: :internal_server_error
    end

    private

    def load_usage_data
      @aggregator = UsageAggregator.new
      @daily_usage = @aggregator.daily_usage
      @totals = @aggregator.total_usage
    end

    def sanitize_error_message(exception)
      # Return user-friendly messages without exposing internal details
      case exception
      when FileReader::InvalidProjectNameError
        exception.message
      when JSON::ParserError
        'Error parsing usage data. Please check your Claude usage files.'
      when Errno::ENOENT, Errno::EACCES
        'Unable to access usage data files. Please check file permissions.'
      else
        'An error occurred while loading usage data. Please try again later.'
      end
    end

    def log_error(exception)
      Rails.logger.error("ClaudeUsage Error: #{exception.class} - #{exception.message}")
      Rails.logger.error(exception.backtrace.join("\n")) if exception.backtrace
    end
  end
end
