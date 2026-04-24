# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Identity::Github::Helpers::AccountDiscovery do
  subject(:discovery) { described_class }

  let(:token_resolver) { Legion::Extensions::Identity::Github::Helpers::TokenResolver }

  # ---- discover_all ----

  describe '.discover_all' do
    context 'when TokenResolver returns accounts' do
      before do
        allow(token_resolver).to receive(:resolve_all).and_return([
                                                                    { token: 'ghp_1', source: :gh_cli,
                                                                      qualifier: 'octocat', default: true },
                                                                    { token: 'ghp_2', source: :env, qualifier: nil,
                                                                      default: false }
                                                                  ])
      end

      it 'returns human accounts with kind and account_type' do
        result = discovery.discover_all
        expect(result.length).to eq(2)
      end

      it 'marks default account as primary' do
        result = discovery.discover_all
        expect(result.first[:account_type]).to eq('primary')
      end

      it 'marks non-default account as secondary' do
        result = discovery.discover_all
        expect(result.last[:account_type]).to eq('secondary')
      end

      it 'sets kind to :human for all accounts' do
        result = discovery.discover_all
        expect(result.all? { |a| a[:kind] == :human }).to be true
      end
    end

    context 'when no accounts are found' do
      before do
        allow(token_resolver).to receive(:resolve_all).and_return([])
      end

      it 'returns an empty array' do
        expect(discovery.discover_all).to eq([])
      end
    end
  end

  # ---- discover_app_installations ----

  describe '.discover_app_installations' do
    context 'when Legion::Settings is not defined' do
      before do
        hide_const('Legion::Settings')
      end

      it 'returns an empty array' do
        expect(discovery.discover_app_installations).to eq([])
      end
    end

    context 'when app config is missing' do
      before do
        allow(Legion::Settings).to receive(:dig).with(:identity, :github, :app).and_return(nil)
      end

      it 'returns an empty array' do
        expect(discovery.discover_app_installations).to eq([])
      end
    end

    context 'when app config is incomplete' do
      before do
        allow(Legion::Settings).to receive(:dig).with(:identity, :github, :app).and_return({ app_id: '12345' })
      end

      it 'returns an empty array (missing client_id)' do
        expect(discovery.discover_app_installations).to eq([])
      end
    end

    context 'when app config is complete' do
      before do
        allow(Legion::Settings).to receive(:dig).with(:identity, :github, :app).and_return(
          { app_id: '12345', client_id: 'Iv1.abc123' }
        )
      end

      it 'returns an empty array (scaffold)' do
        expect(discovery.discover_app_installations).to eq([])
      end
    end
  end
end
