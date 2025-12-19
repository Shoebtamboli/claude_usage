# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in claude_usage.gemspec
gemspec

# Support for testing against specific Rails versions
rails_version = ENV.fetch('RAILS_VERSION', '8.0')
gem 'rails', "~> #{rails_version}.0"

gem "irb"
gem "rake", "~> 13.0"

gem "rspec", "~> 3.0"
gem "simplecov", "~> 0.22", require: false
gem "rubocop", "~> 1.50", require: false
gem "rubocop-rspec", "~> 2.20", require: false
