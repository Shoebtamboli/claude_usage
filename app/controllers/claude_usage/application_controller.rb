# frozen_string_literal: true

module ClaudeUsage
  class ApplicationController < ActionController::Base
    protect_from_forgery with: :exception
    
    # Optional: Add authentication
    # before_action :authenticate_user!
    # before_action :authorize_admin!
  end
end
