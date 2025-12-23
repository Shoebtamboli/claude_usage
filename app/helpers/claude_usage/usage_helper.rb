# frozen_string_literal: true

module ClaudeUsage
  module UsageHelper
    # Format a number with comma separators
    def format_number(number)
      ClaudeUsage::Formatters.format_number(number)
    end

    # Format a dollar amount
    def format_currency(amount)
      ClaudeUsage::Formatters.format_currency(amount)
    end

    # Format a percentage
    def format_percentage(decimal)
      ClaudeUsage::Formatters.format_percentage(decimal)
    end
  end
end
