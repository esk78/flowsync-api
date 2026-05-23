# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Ai::Adapters::AnthropicAdapter do
  it 'sends an Anthropic messages request and returns text' do
    client = build(:ai_client, api_key: 'sk-anthropic', model: 'claude-test')
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/v1/messages') do |env|
        expect(env.request_headers['x-api-key']).to eq(client.api_key)
        expect(JSON.parse(env.body)).to include('model' => 'claude-test')
        [200, { 'content-type' => 'application/json' }, { content: [{ type: 'text', text: '{"ok":true}' }] }.to_json]
      end
    end

    adapter = described_class.new(client, connection: Faraday.new { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect(adapter.complete('prompt')).to eq('{"ok":true}')
  end

  it 'maps retryable statuses without response bodies' do
    client = build(:ai_client)
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/v1/messages') { [500, { 'content-type' => 'application/json' }, { error: 'secret' }.to_json] }
    end

    adapter = described_class.new(client, connection: Faraday.new { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect { adapter.complete('prompt') }.to raise_error(Ai::RetryableProviderError, 'anthropic status 500')
  end

  it 'maps bad response shape as non-retryable' do
    client = build(:ai_client)
    stub_url_validation
    stubs = Faraday::Adapter::Test::Stubs.new do |stub|
      stub.post('/v1/messages') { [200, { 'content-type' => 'application/json' }, { content: [] }.to_json] }
    end

    adapter = described_class.new(client, connection: Faraday.new { |f| f.request :json; f.response :json; f.adapter :test, stubs })

    expect { adapter.complete('prompt') }.to raise_error(Ai::NonRetryableProviderError, /shape/)
  end

  def stub_url_validation
    allow_any_instance_of(Ai::ClientUrlValidator).to receive(:normalize).and_return('https://api.anthropic.com')
  end
end
