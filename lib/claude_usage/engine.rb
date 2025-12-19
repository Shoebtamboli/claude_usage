# frozen_string_literal: true

module ClaudeUsage
  class Engine < ::Rails::Engine
    isolate_namespace ClaudeUsage

    config.generators do |g|
      g.test_framework :rspec
    end

    # Auto-mount routes in host app
    initializer "claude_usage.routes" do |app|
      app.routes.append do
        mount ClaudeUsage::Engine => "/claude-usage", as: :claude_usage_engine
      end
    end

    # Add view paths
    initializer "claude_usage.assets" do |app|
      app.config.assets.paths << root.join("app/assets")
    end
  end
end
