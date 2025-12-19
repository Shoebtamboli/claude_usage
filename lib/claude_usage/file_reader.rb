# frozen_string_literal: true

require 'json'
require 'set'

module ClaudeUsage
  class FileReader
    CLAUDE_PATHS = [
      File.expand_path("~/.config/claude/projects"),
      File.expand_path("~/.claude/projects")
    ].freeze

    def initialize(project_name: nil)
      # Use provided name or auto-detect from Rails.root
      @project_name = project_name || ClaudeUsage.configuration.resolved_project_name
    end

    def read_usage_data
      entries = []
      processed_hashes = Set.new

      jsonl_files.each do |file|
        File.foreach(file) do |line|
          next if line.strip.empty?

          begin
            data = JSON.parse(line)

            # Deduplication
            message_id = data.dig('message', 'id')
            request_id = data['requestId']

            if message_id && request_id
              unique_hash = "#{message_id}:#{request_id}"
              next if processed_hashes.include?(unique_hash)
              processed_hashes.add(unique_hash)
            end

            entries << parse_entry(data)
          rescue JSON::ParserError => e
            logger&.debug "Skipping invalid JSON line: #{e.message}"
          end
        end
      end

      entries
    end

    private

    def claude_paths
      ClaudeUsage.configuration.claude_paths || CLAUDE_PATHS
    end

    def jsonl_files
      files = []
      claude_paths.each do |base_path|
        next unless Dir.exist?(base_path)

        project_dir = File.join(base_path, @project_name)
        next unless Dir.exist?(project_dir)

        files.concat(Dir.glob(File.join(project_dir, '**', '*.jsonl')))
      end
      files.sort_by { |f| File.mtime(f) }
    end

    def parse_entry(data)
      # Handle missing or invalid timestamp
      timestamp = begin
        data['timestamp'] ? Time.parse(data['timestamp']) : Time.now
      rescue ArgumentError
        Time.now
      end

      {
        timestamp: timestamp,
        model: data.dig('message', 'model'),
        input_tokens: data.dig('message', 'usage', 'input_tokens') || 0,
        output_tokens: data.dig('message', 'usage', 'output_tokens') || 0,
        cache_creation_tokens: data.dig('message', 'usage', 'cache_creation_input_tokens') || 0,
        cache_read_tokens: data.dig('message', 'usage', 'cache_read_input_tokens') || 0,
        pre_calculated_cost: data['costUSD']
      }
    end

    def logger
      defined?(Rails) ? Rails.logger : nil
    end
  end
end
