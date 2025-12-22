# frozen_string_literal: true

# Code coverage
if ENV['COVERAGE']
  require 'simplecov'
  SimpleCov.start do
    add_filter '/spec/'
    add_filter '/vendor/'
    enable_coverage :branch
    minimum_coverage line: 45, branch: 20
  end
end

require 'bundler/setup'

# Only load specific gems, not the whole gem (which would require Rails)
require 'json'
require 'time'
require 'logger'

# Create a simple cache mock
class SimpleCache
  def initialize
    @store = {}
  end

  def fetch(key, expires_in: nil) # rubocop:disable Lint/UnusedMethodArgument
    @store[key] ||= yield
  end

  def read(key)
    @store[key]
  end

  def write(key, value, expires_in: nil) # rubocop:disable Lint/UnusedMethodArgument
    @store[key] = value
  end

  def delete(key)
    @store.delete(key)
  end
end

# Mock Rails if not in a Rails environment
unless defined?(Rails)
  # Simple class to mock Rails.root.basename
  class MockBasename
    def to_s
      'test-project'
    end
  end

  # Simple class to mock Rails.root
  class MockRoot
    attr_reader :basename

    def initialize
      @basename = MockBasename.new
    end
  end

  module Rails
    class << self
      def cache
        @cache ||= SimpleCache.new
      end

      def logger
        @logger ||= Logger.new(nil) # Null logger
      end

      def root
        @root ||= MockRoot.new
      end
    end
  end
end

# Now load only the non-engine parts
require_relative '../lib/claude_usage/version'
require_relative '../lib/claude_usage/file_reader'
require_relative '../lib/claude_usage/litellm_pricing_fetcher'
require_relative '../lib/claude_usage/cost_calculator'
require_relative '../lib/claude_usage/usage_aggregator'

# Load the configuration manually
module ClaudeUsage
  class Error < StandardError; end

  class Configuration
    attr_accessor :project_name, :claude_paths, :cache_expiry, :offline_mode, :verify_ssl

    def initialize
      @project_name = nil
      @claude_paths = nil
      @cache_expiry = 3600
      @offline_mode = false
      @verify_ssl = false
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

require 'webmock/rspec'

RSpec.configure do |config|
  # Enable flags like --only-failures and --next-failure
  config.example_status_persistence_file_path = '.rspec_status'

  # Disable RSpec exposing methods globally on `Module` and `main`
  config.disable_monkey_patching!

  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  # Reset configuration before each test
  config.before(:each) do
    ClaudeUsage.reset_configuration!
  end
end
