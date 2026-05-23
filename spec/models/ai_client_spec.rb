# frozen_string_literal: true

require 'rails_helper'

RSpec.describe AiClient, type: :model do
  it { is_expected.to define_enum_for(:provider).with_values(anthropic: 0, openai: 1, openai_compatible: 2).backed_by_column_of_type(:integer) }

  it 'stores api_key encrypted and reports presence' do
    client = create(:ai_client, api_key: 'sk-secret-1234')

    expect(client.api_key).to eq('sk-secret-1234')
    expect(client.ciphertext_for(:api_key)).not_to include('sk-secret-1234')
    expect(client.api_key_present).to be(true)
  end

  it 'masks long and short API keys without exposing raw values' do
    long = build(:ai_client, api_key: 'sk-123456789')
    short = build(:ai_client, api_key: 'abc')

    expect(long.api_key_mask).to eq('sk-...6789')
    expect(short.api_key_mask).to eq('...bc')
  end

  it 'requires base_url for OpenAI-compatible clients' do
    client = build(:ai_client, provider: :openai_compatible, base_url: nil)

    expect(client).not_to be_valid
    expect(client.errors[:base_url]).to include("can't be blank")
  end

  it 'normalizes and validates base_url' do
    client = build(:ai_client, provider: :openai_compatible, base_url: 'https://api.openai.com/v1/?x=1#fragment')

    expect(client).to be_valid
    expect(client.base_url).to eq('https://api.openai.com/v1')
  end

  it 'rejects private base_url hosts' do
    client = build(:ai_client, provider: :openai_compatible, base_url: 'http://127.0.0.1:11434')

    expect(client).not_to be_valid
    expect(client.errors[:base_url]).to include('IP literal hosts are not allowed')
  end

  it 'enforces request bounds' do
    client = build(:ai_client, max_tokens: 0, temperature: 2.5, timeout_seconds: 120)

    expect(client).not_to be_valid
    expect(client.errors[:max_tokens]).to be_present
    expect(client.errors[:temperature]).to be_present
    expect(client.errors[:timeout_seconds]).to be_present
  end

  it 'requires active clients to be enabled' do
    client = build(:ai_client, enabled: false, active: true)

    expect(client).not_to be_valid
    expect(client.errors[:active]).to include('requires enabled client')
  end

  it 'allows only one active client' do
    create(:ai_client, enabled: true, active: true)
    duplicate = build(:ai_client, enabled: true, active: true)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:active]).to include('client already exists')
  end

  it 'activates one enabled client and deactivates others' do
    first = create(:ai_client, enabled: true, active: true)
    second = create(:ai_client, enabled: true, active: false)

    second.activate!

    expect(first.reload).not_to be_active
    expect(second.reload).to be_active
  end
end
