# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Identity::Github do
  subject(:mod) { described_class }

  describe '.settings' do
    context 'when Legion::Settings is not available' do
      it 'returns the default settings hash' do
        settings = mod.settings
        expect(settings).to be_a(Hash)
        expect(settings).to have_key(:app_id)
        expect(settings).to have_key(:private_key)
        expect(settings).to have_key(:installation_id)
        expect(settings).to have_key(:api_url)
      end

      it 'defaults api_url to the public GitHub API' do
        settings = mod.settings
        expect(settings[:api_url]).to eq('https://api.github.com')
      end
    end

    context 'when ENV vars are set' do
      before do
        stub_const('ENV', ENV.to_h.merge(
          'GITHUB_APP_ID'          => '99999',
          'GITHUB_PRIVATE_KEY'     => 'env-key',
          'GITHUB_INSTALLATION_ID' => '11111'
        ))
      end

      it 'reads app_id from GITHUB_APP_ID' do
        expect(mod::SETTINGS_DEFAULTS[:app_id]).to eq('99999')
      end
    end
  end
end
