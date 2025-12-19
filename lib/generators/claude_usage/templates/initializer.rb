# frozen_string_literal: true

ClaudeUsage.configure do |config|
  # Project name - AUTO-DETECTED from Rails.root by default
  # 
  # Claude Code stores projects using the full absolute path with dashes, like:
  # /Users/name/projects/myapp → -Users-name-projects-myapp
  #
  # The gem automatically detects this, so you usually don't need to set it manually.
  # 
  # Only uncomment if auto-detection fails or you need a custom name:
  # config.project_name = "-Users-shoebtamboli-Desktop-github-ecommerce"
  #
  # To see what's auto-detected, run: rake claude_usage:show_project

  # Custom Claude paths (optional)
  # Default paths are already configured:
  # - ~/.config/claude/projects
  # - ~/.claude/projects
  # config.claude_paths = [
  #   File.expand_path("~/.config/claude/projects"),
  #   File.expand_path("~/.claude/projects")
  # ]

  # Pricing cache expiry in seconds (default: 3600 = 1 hour)
  # config.cache_expiry = 3600

  # Offline mode (use cached pricing only, recommended for production)
  # config.offline_mode = false
  
  # SSL verification (disabled by default for macOS compatibility)
  # Enable in production if your certificates are up-to-date
  # config.verify_ssl = false
end

# After installation, verify auto-detection worked:
