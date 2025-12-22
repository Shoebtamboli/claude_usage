# frozen_string_literal: true

ClaudeUsage::Engine.routes.draw do
  root to: 'usage#index'
  get 'json', to: 'usage#show_json', as: :json
end
