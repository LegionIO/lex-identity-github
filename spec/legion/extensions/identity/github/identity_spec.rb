# frozen_string_literal: true

require 'spec_helper'
require 'openssl'
require 'net/http'

RSpec.describe Legion::Extensions::Identity::Github::Identity do
  subject(:identity) { described_class }

  let(:rsa_key)     { OpenSSL::PKey::RSA.generate(2048) }
  let(:pem_key)     { rsa_key.to_pem }
  let(:app_id)      { '12345' }
  let(:install_id)  { '67890' }
  let(:fake_token)  { 'ghs_fakegithubtoken' }
  let(:expires_at)  { (Time.now + 3600).utc.iso8601 }

  let(:base_settings) do
    {
      app_id:          app_id,
      private_key:     pem_key,
      installation_id: install_id,
      api_url:         'https://api.github.com'
    }
  end

  before do
    allow(Legion::Extensions::Identity::Github).to receive(:settings).and_return(base_settings)
  end

  # --- provider contract ---

  describe '.provider_name' do
    it 'returns :github' do
      expect(identity.provider_name).to eq(:github)
    end
  end

  describe '.provider_type' do
    it 'returns :service' do
      expect(identity.provider_type).to eq(:service)
    end
  end

  describe '.facing' do
    it 'returns :machine' do
      expect(identity.facing).to eq(:machine)
    end
  end

  describe '.priority' do
    it 'returns 70' do
      expect(identity.priority).to eq(70)
    end
  end

  describe '.trust_weight' do
    it 'returns 50' do
      expect(identity.trust_weight).to eq(50)
    end
  end

  describe '.capabilities' do
    it 'includes :credentials' do
      expect(identity.capabilities).to include(:credentials)
    end

    it 'includes :outbound_auth' do
      expect(identity.capabilities).to include(:outbound_auth)
    end

    it 'does not include :authenticate' do
      expect(identity.capabilities).not_to include(:authenticate)
    end
  end

  # --- resolve ---

  describe '.resolve' do
    context 'with valid app_id and private_key' do
      it 'returns a hash' do
        expect(identity.resolve).to be_a(Hash)
      end

      it 'sets kind to :machine' do
        expect(identity.resolve[:kind]).to eq(:machine)
      end

      it 'sets source to :github' do
        expect(identity.resolve[:source]).to eq(:github)
      end

      it 'sets persistent to true' do
        expect(identity.resolve[:persistent]).to be true
      end

      it 'sets groups to an empty array' do
        expect(identity.resolve[:groups]).to eq([])
      end

      it 'sets canonical_name with github-app- prefix and normalized app_id' do
        expect(identity.resolve[:canonical_name]).to eq("github-app-#{app_id}")
      end

      it 'includes app_id in metadata' do
        expect(identity.resolve[:metadata][:app_id]).to eq(app_id)
      end

      it 'includes installation_id in metadata' do
        expect(identity.resolve[:metadata][:installation_id]).to eq(install_id)
      end
    end

    context 'when app_id is nil' do
      before do
        allow(Legion::Extensions::Identity::Github).to receive(:settings)
          .and_return(base_settings.merge(app_id: nil))
      end

      it 'returns nil' do
        expect(identity.resolve).to be_nil
      end
    end

    context 'when private_key is nil' do
      before do
        allow(Legion::Extensions::Identity::Github).to receive(:settings)
          .and_return(base_settings.merge(private_key: nil))
      end

      it 'returns nil' do
        expect(identity.resolve).to be_nil
      end
    end
  end

  # --- provide_token ---

  describe '.provide_token' do
    let(:token_response_body) do
      { token: fake_token, expires_at: expires_at, permissions: { contents: 'read' } }.to_json
    end

    let(:http_response) do
      response = instance_double(Net::HTTPSuccess, body: token_response_body)
      allow(response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(true)
      response
    end

    let(:http) do
      http = instance_double(Net::HTTP)
      allow(http).to receive(:use_ssl=)
      allow(http).to receive(:request).and_return(http_response)
      http
    end

    before do
      allow(Net::HTTP).to receive(:new).and_return(http)
    end

    it 'returns a lease-like object' do
      result = identity.provide_token
      expect(result).not_to be_nil
    end

    it 'sets the credential to the token string' do
      result = identity.provide_token
      credential = result.respond_to?(:credential) ? result.credential : result[:credential]
      expect(credential).to eq(fake_token)
    end

    it 'sets renewable to false' do
      result = identity.provide_token
      renewable = result.respond_to?(:renewable) ? result.renewable : result[:renewable]
      expect(renewable).to be false
    end

    it 'sets issued_at' do
      result = identity.provide_token
      issued_at = result.respond_to?(:issued_at) ? result.issued_at : result[:issued_at]
      expect(issued_at).to be_a(Time)
    end

    it 'sets expires_at to the parsed GitHub expiry' do
      result = identity.provide_token
      exp = result.respond_to?(:expires_at) ? result.expires_at : result[:expires_at]
      expect(exp).to be_a(Time)
    end

    context 'when installation_id is nil' do
      before do
        allow(Legion::Extensions::Identity::Github).to receive(:settings)
          .and_return(base_settings.merge(installation_id: nil))
      end

      it 'returns nil' do
        expect(identity.provide_token).to be_nil
      end
    end

    context 'when app_id is nil' do
      before do
        allow(Legion::Extensions::Identity::Github).to receive(:settings)
          .and_return(base_settings.merge(app_id: nil))
      end

      it 'returns nil' do
        expect(identity.provide_token).to be_nil
      end
    end

    context 'when the HTTP response is not success' do
      let(:bad_response) do
        response = instance_double(Net::HTTPUnauthorized)
        allow(response).to receive(:is_a?).with(Net::HTTPSuccess).and_return(false)
        response
      end

      before do
        allow(http).to receive(:request).and_return(bad_response)
      end

      it 'returns nil' do
        expect(identity.provide_token).to be_nil
      end
    end

    context 'when the private key is invalid PEM' do
      before do
        allow(Legion::Extensions::Identity::Github).to receive(:settings)
          .and_return(base_settings.merge(private_key: 'not-a-real-key'))
      end

      it 'returns nil without raising' do
        expect { identity.provide_token }.not_to raise_error
        expect(identity.provide_token).to be_nil
      end
    end
  end

  # --- normalize ---

  describe '.normalize' do
    it 'lowercases the value' do
      expect(identity.normalize('GitHub-App-123')).to eq('github-app-123')
    end

    it 'replaces dots and special chars with underscores' do
      expect(identity.normalize('github.app.123')).to eq('github_app_123')
    end

    it 'preserves hyphens' do
      expect(identity.normalize('github-app-123')).to eq('github-app-123')
    end

    it 'preserves underscores' do
      expect(identity.normalize('github_app_123')).to eq('github_app_123')
    end

    it 'strips leading and trailing whitespace' do
      expect(identity.normalize('  app  ')).to eq('app')
    end

    it 'handles nil by converting to empty string with underscores' do
      expect(identity.normalize(nil)).to eq('')
    end

    it 'handles empty string' do
      expect(identity.normalize('')).to eq('')
    end
  end

  # --- top-level module ---

  describe 'Legion::Extensions::Identity::Github' do
    subject(:mod) { Legion::Extensions::Identity::Github }

    it 'declares itself as an identity provider' do
      expect(mod.identity_provider?).to be true
    end

    it 'is not remote invocable' do
      expect(mod.remote_invocable?).to be false
    end

    it 'delegates provider_name to Identity' do
      expect(mod.provider_name).to eq(:github)
    end

    it 'delegates provider_type to Identity' do
      expect(mod.provider_type).to eq(:service)
    end

    it 'delegates facing to Identity' do
      expect(mod.facing).to eq(:machine)
    end
  end
end
