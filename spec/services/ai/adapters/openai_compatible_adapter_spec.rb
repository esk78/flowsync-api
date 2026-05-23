# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::Adapters::OpenaiCompatibleAdapter do
  it 'posts to the configured compatible base URL' do
    client = build(:ai_client, provider: :openai_compatible, base_url: 'https://api.openai.com/v1', api_key: 'sk-compatible')
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/chat/completions') do |env|
        expect(env.request_headers['Authorization']).to eq("Bearer #{client.api_key}")
        [200, { 'content-type' => 'application/json' }, { choices: [{ message: { content: '{"ok":true}' } }] }.to_json]
      end
    end

    adapter = described_class.new(client, connection: Faraday.new(url: client.base_url) { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect(adapter.complete('prompt')).to eq('{"ok":true}')
  end

  it 'maps rate limits as retryable' do
    client = build(:ai_client, provider: :openai_compatible, base_url: 'https://api.openai.com/v1')
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/chat/completions') { [429, { 'content-type' => 'application/json' }, { error: 'secret' }.to_json] }
    end

    adapter = described_class.new(client, connection: Faraday.new(url: client.base_url) { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect { adapter.complete('prompt') }.to raise_error(Ai::RetryableProviderError, 'openai_compatible status 429')
  end

  def stub_url_validation
    allow_any_instance_of(Ai::ClientUrlValidator).to receive(:normalize).and_return('https://api.openai.com/v1')
  end
end
