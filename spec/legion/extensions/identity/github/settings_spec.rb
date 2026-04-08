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

    context 'settings keys' do
      it 'SETTINGS_DEFAULTS includes all expected keys' do
        keys = mod::SETTINGS_DEFAULTS.keys
        expect(keys).to include(:app_id, :private_key, :installation_id, :api_url)
      end

      it 'SETTINGS_DEFAULTS is frozen' do
        expect(mod::SETTINGS_DEFAULTS).to be_frozen
      end
    end
  end
end
