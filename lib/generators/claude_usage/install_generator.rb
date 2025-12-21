# frozen_string_literal: true

require 'rails/generators'

module ClaudeUsage
  module Generators
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path('templates', __dir__)

      desc 'Creates ClaudeUsage initializer and shows setup instructions'

      def copy_initializer
        @detected_project_name = detect_project_name
        template 'initializer.rb', 'config/initializers/claude_usage.rb'
      end

      def show_readme
        readme 'README' if behavior == :invoke
      end

      private

      def detect_project_name
        # Same logic as resolved_project_name in ClaudeUsage::Configuration
        if defined?(Rails) && Rails.root
          Rails.root.to_s.sub(%r{^/}, '').gsub('/', '-').prepend('-')
        else
          'your-project-name'
        end
      end
    end
  end
end
