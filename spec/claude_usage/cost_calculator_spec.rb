# frozen_string_literal: true

RSpec.describe ClaudeUsage::CostCalculator do
  let(:calculator) { described_class.new }

  describe "#calculate_cost" do
    context "when pre-calculated cost is available" do
      it "returns the pre-calculated cost" do
        entry = {
          model: "claude-sonnet-4-20250514",
          input_tokens: 1000,
          output_tokens: 500,
          cache_creation_tokens: 0,
          cache_read_tokens: 0,
          pre_calculated_cost: 0.05
        }

        expect(calculator.calculate_cost(entry)).to eq(0.05)
      end
    end

    context "when pricing data is not available" do
      it "returns 0" do
        allow_any_instance_of(ClaudeUsage::LiteLLMPricingFetcher)
          .to receive(:get_model_pricing).and_return(nil)

        entry = {
          model: "unknown-model",
          input_tokens: 1000,
          output_tokens: 500,
          cache_creation_tokens: 0,
          cache_read_tokens: 0,
          pre_calculated_cost: nil
        }

        expect(calculator.calculate_cost(entry)).to eq(0)
      end
    end

    context "with tiered pricing" do
      let(:pricing) do
        {
          input_cost_per_token: 0.000003,
          output_cost_per_token: 0.000015,
          input_cost_per_token_above_200k: 0.0000015,
          output_cost_per_token_above_200k: 0.0000075,
          cache_creation_input_token_cost: 0.00000375,
          cache_read_input_token_cost: 0.0000003
        }
      end

      before do
        allow_any_instance_of(ClaudeUsage::LiteLLMPricingFetcher)
          .to receive(:get_model_pricing).and_return(pricing)
      end

      it "calculates cost with tokens below threshold" do
        entry = {
          model: "claude-sonnet-4",
          input_tokens: 100_000,
          output_tokens: 50_000,
          cache_creation_tokens: 0,
          cache_read_tokens: 0,
          pre_calculated_cost: nil
        }

        expected = (100_000 * 0.000003) + (50_000 * 0.000015)
        expect(calculator.calculate_cost(entry)).to be_within(0.0001).of(expected)
      end

      it "calculates cost with tokens above threshold" do
        entry = {
          model: "claude-sonnet-4",
          input_tokens: 250_000,
          output_tokens: 50_000,
          cache_creation_tokens: 0,
          cache_read_tokens: 0,
          pre_calculated_cost: nil
        }

        # 200k at base rate + 50k at tiered rate
        input_cost = (200_000 * 0.000003) + (50_000 * 0.0000015)
        output_cost = 50_000 * 0.000015
        expected = input_cost + output_cost

        expect(calculator.calculate_cost(entry)).to be_within(0.0001).of(expected)
      end

      it "includes cache token costs" do
        entry = {
          model: "claude-sonnet-4",
          input_tokens: 10_000,
          output_tokens: 5_000,
          cache_creation_tokens: 50_000,
          cache_read_tokens: 100_000,
          pre_calculated_cost: nil
        }

        expected = (10_000 * 0.000003) + 
                   (5_000 * 0.000015) + 
                   (50_000 * 0.00000375) + 
                   (100_000 * 0.0000003)

        expect(calculator.calculate_cost(entry)).to be_within(0.0001).of(expected)
      end
    end
  end
end
