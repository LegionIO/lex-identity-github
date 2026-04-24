# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Identity::Github::Helpers::ApiClient do
  subject(:client) { described_class }

  let(:token) { 'ghp_test_token_1234567890' }

  describe '.fetch_user' do
    let(:user_response_body) do
      {
        'login'        => 'octocat',
        'name'         => 'The Octocat',
        'email'        => 'octocat@github.com',
        'bio'          => 'I am an octocat',
        'company'      => 'GitHub',
        'location'     => 'San Francisco',
        'public_repos' => 42,
        'followers'    => 1000,
        'created_at'   => '2008-01-14T04:33:35Z'
      }.to_json
    end

    context 'when the API returns 200' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)

        response = instance_double(Net::HTTPOK, body: user_response_body)
        allow(http_double).to receive(:request).and_return(response)
      end

      it 'returns a hash with symbolized keys' do
        expect(client.fetch_user(token)).to be_a(Hash)
      end

      it 'maps login correctly' do
        expect(client.fetch_user(token)[:login]).to eq('octocat')
      end

      it 'maps name correctly' do
        expect(client.fetch_user(token)[:name]).to eq('The Octocat')
      end

      it 'maps email correctly' do
        expect(client.fetch_user(token)[:email]).to eq('octocat@github.com')
      end

      it 'maps bio correctly' do
        expect(client.fetch_user(token)[:bio]).to eq('I am an octocat')
      end

      it 'maps company correctly' do
        expect(client.fetch_user(token)[:company]).to eq('GitHub')
      end

      it 'maps location correctly' do
        expect(client.fetch_user(token)[:location]).to eq('San Francisco')
      end

      it 'maps public_repos correctly' do
        expect(client.fetch_user(token)[:public_repos]).to eq(42)
      end

      it 'maps followers correctly' do
        expect(client.fetch_user(token)[:followers]).to eq(1000)
      end

      it 'maps created_at correctly' do
        expect(client.fetch_user(token)[:created_at]).to eq('2008-01-14T04:33:35Z')
      end
    end

    context 'when the API returns an error response' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)

        response = instance_double(Net::HTTPUnauthorized, body: '{"message":"Bad credentials"}')
        allow(http_double).to receive(:request).and_return(response)
      end

      it 'returns nil when login is missing' do
        expect(client.fetch_user(token)).to be_nil
      end
    end

    context 'when a network error occurs' do
      before do
        allow(Net::HTTP).to receive(:new).and_raise(Errno::ECONNREFUSED)
      end

      it 'returns nil' do
        expect(client.fetch_user(token)).to be_nil
      end
    end
  end

  describe '.fetch_orgs' do
    context 'when the API returns an array of orgs' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)

        orgs_json = [
          { 'login' => 'LegionIO', 'description' => 'Legion IO org' },
          { 'login' => 'acme-corp', 'description' => 'Acme Corp' }
        ].to_json
        response = instance_double(Net::HTTPOK, body: orgs_json)
        allow(http_double).to receive(:request).and_return(response)
      end

      it 'returns an array of org hashes' do
        result = client.fetch_orgs(token)
        expect(result.length).to eq(2)
      end

      it 'maps login correctly' do
        expect(client.fetch_orgs(token).first[:login]).to eq('LegionIO')
      end

      it 'maps description correctly' do
        expect(client.fetch_orgs(token).first[:description]).to eq('Legion IO org')
      end
    end

    context 'when the API returns a non-array response' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)

        response = instance_double(Net::HTTPUnauthorized, body: '{"message":"Bad credentials"}')
        allow(http_double).to receive(:request).and_return(response)
      end

      it 'returns an empty array' do
        expect(client.fetch_orgs(token)).to eq([])
      end
    end

    context 'when a network error occurs' do
      before do
        allow(Net::HTTP).to receive(:new).and_raise(Errno::ECONNREFUSED)
      end

      it 'returns an empty array' do
        expect(client.fetch_orgs(token)).to eq([])
      end
    end
  end

  describe '.api_get' do
    context 'when the request succeeds' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)

        response = instance_double(Net::HTTPOK, body: '{"key":"value"}')
        allow(http_double).to receive(:request).and_return(response)
      end

      it 'parses JSON response' do
        expect(client.api_get('/test', token)).to eq({ 'key' => 'value' })
      end
    end

    context 'when a timeout occurs' do
      before do
        http_double = instance_double(Net::HTTP)
        allow(Net::HTTP).to receive(:new).and_return(http_double)
        allow(http_double).to receive(:use_ssl=)
        allow(http_double).to receive(:open_timeout=)
        allow(http_double).to receive(:read_timeout=)
        allow(http_double).to receive(:request).and_raise(Net::ReadTimeout)
      end

      it 'returns nil' do
        expect(client.api_get('/test', token)).to be_nil
      end
    end
  end
end
