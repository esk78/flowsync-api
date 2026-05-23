# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::ProviderDispatcher do
  it 'raises when there is no active client' do
    expect {
      described_class.new.complete('prompt')
    }.to raise_error(Ai::NonRetryableProviderError, /active AI client/)
  end

  it 'routes anthropic clients to the Anthropic adapter' do
    client = build(:ai_client, provider: :anthropic)
    adapter = instance_double(Ai::Adapters::AnthropicAdapter, complete: 'ok')

    allow(Ai::Adapters::AnthropicAdapter).to receive(:new).with(client).and_return(adapter)

    expect(described_class.new(client).complete('prompt')).to eq('ok')
  end

  it 'routes openai clients to the OpenAI adapter' do
    client = build(:ai_client, provider: :openai)
    adapter = instance_double(Ai::Adapters::OpenaiAdapter, complete: 'ok')

    allow(Ai::Adapters::OpenaiAdapter).to receive(:new).with(client).and_return(adapter)

    expect(described_class.new(client).complete('prompt')).to eq('ok')
  end

  it 'routes compatible clients to the OpenAI-compatible adapter' do
    client = build(:ai_client, provider: :openai_compatible, base_url: 'https://api.openai.com/v1')
    adapter = instance_double(Ai::Adapters::OpenaiCompatibleAdapter, complete: 'ok')

    allow(Ai::Adapters::OpenaiCompatibleAdapter).to receive(:new).with(client).and_return(adapter)

    expect(described_class.new(client).complete('prompt')).to eq('ok')
  end
end
