# frozen_string_literal: true

require 'rails/generators'

module ClaudeUsage
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path('templates', __dir__)

      desc 'Creates ClaudeUsage initializer and shows setup instructions'

      def copy_initializer
        template 'initializer.rb', 'config/initializers/claude_usage.rb'
      end

      def show_readme
        readme 'README' if behavior == :invoke
      end
    end
  end
end
