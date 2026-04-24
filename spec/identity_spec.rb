# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Identity::Github::Identity do
  subject(:identity) { described_class }

  let(:token_resolver) { Legion::Extensions::Identity::Github::Helpers::TokenResolver }
  let(:api_client)     { Legion::Extensions::Identity::Github::Helpers::ApiClient }
  let(:account_discovery) { Legion::Extensions::Identity::Github::Helpers::AccountDiscovery }

  # ---- Provider contract interface ----

  describe '.provider_name' do
    it 'returns :github' do
      expect(identity.provider_name).to eq(:github)
    end
  end

  describe '.provider_type' do
    it 'returns :profile' do
      expect(identity.provider_type).to eq(:profile)
    end
  end

  describe '.priority' do
    it 'returns 0' do
      expect(identity.priority).to eq(0)
    end
  end

  describe '.trust_weight' do
    it 'returns 80' do
      expect(identity.trust_weight).to eq(80)
    end
  end

  describe '.trust_level' do
    it 'returns :authenticated' do
      expect(identity.trust_level).to eq(:authenticated)
    end
  end

  describe '.capabilities' do
    it 'includes :profile, :credential, :interactive' do
      expect(identity.capabilities).to include(:profile, :credential, :interactive)
    end
  end

  # ---- normalize ----

  describe '.normalize' do
    it 'downcases and strips' do
      expect(identity.normalize('  OctoCAT  ')).to eq('octocat')
    end

    it 'removes characters that are not alphanumeric, underscore, or hyphen' do
      expect(identity.normalize('user.name!')).to eq('username')
    end

    it 'preserves hyphens and underscores' do
      expect(identity.normalize('my-user_name')).to eq('my-user_name')
    end

    it 'handles nil via to_s' do
      expect(identity.normalize(nil)).to eq('')
    end

    it 'handles symbol input' do
      expect(identity.normalize(:octocat)).to eq('octocat')
    end
  end

  # ---- resolve ----

  describe '.resolve' do
    context 'when no token is available' do
      before do
        allow(token_resolver).to receive(:resolve_default).and_return(nil)
      end

      it 'returns nil' do
        expect(identity.resolve).to be_nil
      end
    end

    context 'when token exists but API fails' do
      before do
        allow(token_resolver).to receive(:resolve_default).and_return({ token: 'ghp_fake', source: :env,
                                                                        qualifier: nil, default: true })
        allow(api_client).to receive(:fetch_user).with('ghp_fake').and_return(nil)
      end

      it 'returns nil' do
        expect(identity.resolve).to be_nil
      end
    end

    context 'when token and API both succeed' do
      let(:profile) do
        {
          login:        'octocat',
          name:         'The Octocat',
          email:        'octocat@github.com',
          bio:          'I am an octocat',
          company:      'GitHub',
          location:     'San Francisco',
          public_repos: 42,
          followers:    1000,
          created_at:   '2008-01-14T04:33:35Z'
        }
      end

      before do
        allow(token_resolver).to receive(:resolve_default).and_return({ token: 'ghp_real', source: :gh_cli,
                                                                        qualifier: nil, default: true })
        allow(api_client).to receive(:fetch_user).with('ghp_real').and_return(profile)
      end

      it 'returns a hash' do
        expect(identity.resolve).to be_a(Hash)
      end

      it 'sets kind to :human' do
        expect(identity.resolve[:kind]).to eq(:human)
      end

      it 'sets source to :github' do
        expect(identity.resolve[:source]).to eq(:github)
      end

      it 'sets provider_identity to the login' do
        expect(identity.resolve[:provider_identity]).to eq('octocat')
      end

      it 'sets default to true' do
        expect(identity.resolve[:default]).to be true
      end

      it 'includes the full profile' do
        expect(identity.resolve[:profile]).to eq(profile)
      end
    end
  end

  # ---- resolve_all ----

  describe '.resolve_all' do
    context 'when no accounts are discovered' do
      before do
        allow(account_discovery).to receive(:discover_all).and_return([])
      end

      it 'returns an empty array' do
        expect(identity.resolve_all).to eq([])
      end
    end

    context 'when accounts are discovered' do
      let(:profile_primary) do
        { login: 'octocat', name: 'Octocat', email: nil, bio: nil, company: nil,
          location: nil, public_repos: 10, followers: 5, created_at: '2020-01-01T00:00:00Z' }
      end
      let(:profile_secondary) do
        { login: 'octocat-work', name: 'Octocat Work', email: nil, bio: nil, company: nil,
          location: nil, public_repos: 3, followers: 1, created_at: '2021-06-01T00:00:00Z' }
      end

      before do
        allow(account_discovery).to receive(:discover_all).and_return([
                                                                        { token: 'ghp_1', kind: :human, default: true,
                                                                          account_type: 'primary' },
                                                                        { token: 'ghp_2', kind: :human,
                                                                          default: false,
                                                                          account_type: 'secondary' }
                                                                      ])
        allow(api_client).to receive(:fetch_user).with('ghp_1').and_return(profile_primary)
        allow(api_client).to receive(:fetch_user).with('ghp_2').and_return(profile_secondary)
      end

      it 'returns an array of identity hashes' do
        expect(identity.resolve_all.length).to eq(2)
      end

      it 'sets the first account as default' do
        expect(identity.resolve_all.first[:default]).to be true
      end

      it 'sets the second account as non-default' do
        expect(identity.resolve_all.last[:default]).to be false
      end

      it 'sets qualifier to the login' do
        expect(identity.resolve_all.first[:qualifier]).to eq('octocat')
      end

      it 'sets account_type' do
        expect(identity.resolve_all.last[:account_type]).to eq('secondary')
      end
    end

    context 'when API fails for one account' do
      before do
        allow(account_discovery).to receive(:discover_all).and_return([
                                                                        { token: 'ghp_ok', kind: :human, default: true,
                                                                          account_type: 'primary' },
                                                                        { token: 'ghp_bad', kind: :human,
                                                                          default: false, account_type: 'secondary' }
                                                                      ])
        allow(api_client).to receive(:fetch_user).with('ghp_ok').and_return(
          { login: 'gooduser', name: 'Good', email: nil, bio: nil, company: nil,
            location: nil, public_repos: 1, followers: 0, created_at: '2020-01-01T00:00:00Z' }
        )
        allow(api_client).to receive(:fetch_user).with('ghp_bad').and_return(nil)
      end

      it 'compacts out the nil result' do
        expect(identity.resolve_all.length).to eq(1)
      end
    end
  end

  # ---- resolve_qualifier ----

  describe '.resolve_qualifier' do
    before do
      identity.build_org_map([]) # initialize @org_map
      identity.instance_variable_set(:@org_map, { 'LegionIO' => 'octocat', 'acme-corp' => 'octocat-work' })
    end

    after do
      identity.instance_variable_set(:@org_map, nil)
    end

    it 'resolves by org name' do
      expect(identity.resolve_qualifier(org: 'LegionIO')).to eq('octocat')
    end

    it 'resolves by repo owner' do
      expect(identity.resolve_qualifier(repo: 'acme-corp/widget')).to eq('octocat-work')
    end

    it 'resolves by URL' do
      expect(identity.resolve_qualifier(url: 'https://github.com/LegionIO/legion')).to eq('octocat')
    end

    it 'returns nil for unknown org' do
      expect(identity.resolve_qualifier(org: 'unknown-org')).to be_nil
    end

    it 'returns nil when org_map is not set' do
      identity.instance_variable_set(:@org_map, nil)
      expect(identity.resolve_qualifier(org: 'LegionIO')).to be_nil
    end
  end

  # ---- build_org_map ----

  describe '.build_org_map' do
    before do
      allow(api_client).to receive(:fetch_orgs).with('ghp_1').and_return(
        [
          { login: 'OrgA', description: 'Org A' },
          { login: 'OrgB', description: 'Org B' }
        ]
      )
    end

    after do
      identity.instance_variable_set(:@org_map, nil)
    end

    it 'builds a map from org login to qualifier' do
      result = identity.build_org_map([{ token: 'ghp_1', qualifier: 'octocat', provider_identity: 'octocat' }])
      expect(result).to eq({ 'OrgA' => 'octocat', 'OrgB' => 'octocat' })
    end

    it 'falls back to provider_identity when qualifier is nil' do
      result = identity.build_org_map([{ token: 'ghp_1', qualifier: nil, provider_identity: 'fallback-user' }])
      expect(result['OrgA']).to eq('fallback-user')
    end
  end
end
