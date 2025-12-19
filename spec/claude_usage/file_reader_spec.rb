# frozen_string_literal: true

require 'tmpdir'
require 'fileutils'

RSpec.describe ClaudeUsage::FileReader do
  let(:project_name) { "test-project" }
  let(:reader) { described_class.new(project_name: project_name) }

  describe "#read_usage_data" do
    it "returns an empty array when no files exist" do
      expect(reader.read_usage_data).to eq([])
    end

    context "with valid JSONL data" do
      let(:temp_dir) { Dir.mktmpdir }
      let(:project_dir) { File.join(temp_dir, project_name) }
      let(:jsonl_file) { File.join(project_dir, "session.jsonl") }

      before do
        allow(ClaudeUsage.configuration).to receive(:claude_paths).and_return([temp_dir])
        FileUtils.mkdir_p(project_dir)
      end

      after do
        FileUtils.rm_rf(temp_dir)
      end

      it "parses JSONL entries correctly" do
        File.write(jsonl_file, <<~JSONL)
          {"timestamp":"2025-12-19T10:00:00.000Z","message":{"id":"msg_1","model":"claude-sonnet-4","usage":{"input_tokens":100,"output_tokens":50,"cache_creation_input_tokens":0,"cache_read_input_tokens":0}},"requestId":"req_1","costUSD":0.001}
          {"timestamp":"2025-12-19T11:00:00.000Z","message":{"id":"msg_2","model":"claude-sonnet-4","usage":{"input_tokens":200,"output_tokens":100,"cache_creation_input_tokens":50,"cache_read_input_tokens":100}},"requestId":"req_2"}
        JSONL

        entries = reader.read_usage_data

        expect(entries.size).to eq(2)
        
        expect(entries[0][:model]).to eq("claude-sonnet-4")
        expect(entries[0][:input_tokens]).to eq(100)
        expect(entries[0][:output_tokens]).to eq(50)
        expect(entries[0][:pre_calculated_cost]).to eq(0.001)

        expect(entries[1][:input_tokens]).to eq(200)
        expect(entries[1][:cache_creation_tokens]).to eq(50)
        expect(entries[1][:cache_read_tokens]).to eq(100)
      end

      it "deduplicates entries with same message ID and request ID" do
        File.write(jsonl_file, <<~JSONL)
          {"timestamp":"2025-12-19T10:00:00.000Z","message":{"id":"msg_1","model":"claude-sonnet-4","usage":{"input_tokens":100,"output_tokens":50}},"requestId":"req_1"}
          {"timestamp":"2025-12-19T10:00:00.000Z","message":{"id":"msg_1","model":"claude-sonnet-4","usage":{"input_tokens":100,"output_tokens":50}},"requestId":"req_1"}
        JSONL

        entries = reader.read_usage_data

        expect(entries.size).to eq(1)
      end

      it "skips invalid JSON lines" do
        File.write(jsonl_file, <<~JSONL)
          {"timestamp":"2025-12-19T10:00:00.000Z","message":{"id":"msg_1","model":"claude-sonnet-4","usage":{"input_tokens":100,"output_tokens":50}},"requestId":"req_1"}
          invalid json line
          {"timestamp":"2025-12-19T11:00:00.000Z","message":{"id":"msg_2","model":"claude-sonnet-4","usage":{"input_tokens":200,"output_tokens":100}},"requestId":"req_2"}
        JSONL

        entries = reader.read_usage_data

        expect(entries.size).to eq(2)
      end

      it "skips empty lines" do
        File.write(jsonl_file, <<~JSONL)
          {"timestamp":"2025-12-19T10:00:00.000Z","message":{"id":"msg_1","model":"claude-sonnet-4","usage":{"input_tokens":100,"output_tokens":50}},"requestId":"req_1"}

          {"timestamp":"2025-12-19T11:00:00.000Z","message":{"id":"msg_2","model":"claude-sonnet-4","usage":{"input_tokens":200,"output_tokens":100}},"requestId":"req_2"}
        JSONL

        entries = reader.read_usage_data

        expect(entries.size).to eq(2)
      end
    end
  end
end
