# frozen_string_literal: true

RSpec.describe ClaudeUsage do
  it 'has a version number' do
    expect(ClaudeUsage::VERSION).not_to be nil
  end

  describe '.configure' do
    it 'allows configuration' do
      ClaudeUsage.configure do |config|
        config.project_name = 'test-app'
        config.offline_mode = true
      end

      expect(ClaudeUsage.configuration.project_name).to eq('test-app')
      expect(ClaudeUsage.configuration.offline_mode).to be true
    end
  end

  describe '.reset_configuration!' do
    it 'resets configuration to defaults' do
      ClaudeUsage.configure do |config|
        config.project_name = 'custom'
      end

      ClaudeUsage.reset_configuration!

      expect(ClaudeUsage.configuration.project_name).to be_nil
    end
  end
end
