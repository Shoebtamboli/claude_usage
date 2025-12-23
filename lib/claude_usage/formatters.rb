# frozen_string_literal: true

module ClaudeUsage
  # Shared formatting utilities for displaying usage data
  module Formatters
    module_function

    # Format a number with comma separators
    # Example: 1234567 => "1,234,567"
    def format_number(number)
      return '0' if number.nil? || number.zero?

      number.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
    end

    # Format a dollar amount with 2 decimal places
    # Example: 1.234 => "$1.23"
    def format_currency(amount)
      return '$0.00' if amount.nil? || amount.zero?

      format('$%.2f', amount)
    end

    # Format a percentage with 1 decimal place
    # Example: 0.1234 => "12.3%"
    def format_percentage(decimal)
      return '0.0%' if decimal.nil? || decimal.zero?

      format('%.1f%%', decimal * 100)
    end
  end
end
