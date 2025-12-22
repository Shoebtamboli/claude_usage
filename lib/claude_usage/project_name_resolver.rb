# frozen_string_literal: true

module ClaudeUsage
  # Shared utility for detecting and resolving project names
  module ProjectNameResolver
    module_function

    # Auto-detect project name from Rails.root
    # Converts: /Users/name/projects/myapp → -Users-name-projects-myapp
    def detect_from_rails_root
      return nil unless defined?(Rails) && Rails.root

      # Claude Code uses the absolute path with dashes as the folder name
      # Remove leading slash, then replace remaining slashes with dashes, then prepend dash
      Rails.root.to_s.sub(%r{^/}, '').gsub('/', '-').prepend('-')
    end

    # Get the project name with fallback
    def resolve(configured_name = nil, fallback: 'your-project-name')
      configured_name || detect_from_rails_root || fallback
    end
  end
end
