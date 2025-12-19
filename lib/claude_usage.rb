# frozen_string_literal: true

require_relative "claude_usage/version"

# Only require engine if Rails is defined
require_relative "claude_usage/engine" if defined?(Rails)

module ClaudeUsage
  class Error < StandardError; end

  # Configuration
  class Configuration
    attr_accessor :project_name, :claude_paths, :cache_expiry, :offline_mode, :verify_ssl

    def initialize
      @project_name = nil # Will auto-detect from Rails.root if not set
      @claude_paths = nil # Will use defaults if not set
      @cache_expiry = 3600 # 1 hour in seconds
      @offline_mode = false
      @verify_ssl = false # Disabled by default for macOS compatibility
    end

    # Auto-detect project name from Rails.root
    # Converts: /Users/name/projects/myapp → -Users-name-projects-myapp
    def resolved_project_name
      return @project_name if @project_name

      if defined?(Rails) && Rails.root
        # Claude Code uses the absolute path with dashes as the folder name
        # Remove leading slash, then replace remaining slashes with dashes, then prepend dash
        Rails.root.to_s.sub(/^\//, '').gsub('/', '-').prepend('-')
      else
        nil
      end
    end
  end

  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset_configuration!
      @configuration = Configuration.new
    end
  end
end

# Load service objects
require_relative "claude_usage/file_reader"
require_relative "claude_usage/litellm_pricing_fetcher"
require_relative "claude_usage/cost_calculator"
require_relative "claude_usage/usage_aggregator"

