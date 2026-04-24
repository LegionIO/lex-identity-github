# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Identity::Github::Helpers::TokenResolver do
  subject(:resolver) { described_class }

  # ---- resolve_env ----

  describe '.resolve_env' do
    context 'when GITHUB_TOKEN is set' do
      before { allow(ENV).to receive(:fetch).and_call_original }

      it 'returns the GITHUB_TOKEN value' do
        allow(ENV).to receive(:fetch).with('GITHUB_TOKEN', nil).and_return('ghp_github_token')
        expect(resolver.resolve_env).to eq('ghp_github_token')
      end
    end

    context 'when only GH_TOKEN is set' do
      before { allow(ENV).to receive(:fetch).and_call_original }

      it 'returns the GH_TOKEN value' do
        allow(ENV).to receive(:fetch).with('GITHUB_TOKEN', nil).and_return(nil)
        allow(ENV).to receive(:fetch).with('GH_TOKEN', nil).and_return('ghp_gh_token')
        expect(resolver.resolve_env).to eq('ghp_gh_token')
      end
    end

    context 'when only GITHUB_PERSONAL_ACCESS_TOKEN is set' do
      before { allow(ENV).to receive(:fetch).and_call_original }

      it 'returns the GITHUB_PERSONAL_ACCESS_TOKEN value' do
        allow(ENV).to receive(:fetch).with('GITHUB_TOKEN', nil).and_return(nil)
        allow(ENV).to receive(:fetch).with('GH_TOKEN', nil).and_return(nil)
        allow(ENV).to receive(:fetch).with('GITHUB_PERSONAL_ACCESS_TOKEN', nil).and_return('ghp_pat')
        expect(resolver.resolve_env).to eq('ghp_pat')
      end
    end

    context 'when no env vars are set' do
      before { allow(ENV).to receive(:fetch).and_call_original }

      it 'returns nil' do
        allow(ENV).to receive(:fetch).with('GITHUB_TOKEN', nil).and_return(nil)
        allow(ENV).to receive(:fetch).with('GH_TOKEN', nil).and_return(nil)
        allow(ENV).to receive(:fetch).with('GITHUB_PERSONAL_ACCESS_TOKEN', nil).and_return(nil)
        expect(resolver.resolve_env).to be_nil
      end
    end
  end

  # ---- parse_gh_auth_status ----

  describe '.parse_gh_auth_status' do
    context 'with a single active account' do
      let(:output) do
        <<~STATUS
          github.com
            Logged in to github.com account octocat (keyring)
            Active account: true
            Git operations protocol: https
            Token: gho_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
            Token scopes: gist, read:org, repo
        STATUS
      end

      it 'parses one account' do
        # Stub the backtick call for fetching the token
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_parsed\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.length).to eq(1)
      end

      it 'sets default to true for the active account' do
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_parsed\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.first[:default]).to be true
      end

      it 'sets qualifier to the username' do
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_parsed\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.first[:qualifier]).to eq('octocat')
      end

      it 'sets source to :gh_cli' do
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_parsed\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.first[:source]).to eq(:gh_cli)
      end
    end

    context 'with multiple accounts' do
      let(:output) do
        <<~STATUS
          github.com
            Logged in to github.com account octocat (keyring)
            Active account: true
            Git operations protocol: https
            Token: gho_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
            Token scopes: gist, read:org, repo

            Logged in to github.com account octocat-work (keyring)
            Active account: false
            Git operations protocol: https
            Token: gho_yyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyyy
            Token scopes: repo
        STATUS
      end

      it 'parses both accounts' do
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_1\n")
        allow(resolver).to receive(:`).with('gh auth token --user octocat-work 2>/dev/null').and_return("ghp_2\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.length).to eq(2)
      end

      it 'marks the first as default and second as non-default' do
        allow(resolver).to receive(:`).with('gh auth token --user octocat 2>/dev/null').and_return("ghp_1\n")
        allow(resolver).to receive(:`).with('gh auth token --user octocat-work 2>/dev/null').and_return("ghp_2\n")
        result = resolver.parse_gh_auth_status(output)
        expect(result.first[:default]).to be true
        expect(result.last[:default]).to be false
      end
    end

    context 'with empty output' do
      it 'returns an empty array' do
        expect(resolver.parse_gh_auth_status('')).to eq([])
      end
    end
  end

  # ---- resolve_default ----

  describe '.resolve_default' do
    context 'when gh CLI provides a token' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_default).and_return({ token: 'ghp_cli', source: :gh_cli,
                                                                         qualifier: nil, default: true })
      end

      it 'returns the gh CLI token' do
        expect(resolver.resolve_default[:token]).to eq('ghp_cli')
      end

      it 'sets source to :gh_cli' do
        expect(resolver.resolve_default[:source]).to eq(:gh_cli)
      end
    end

    context 'when gh CLI is unavailable but ENV is set' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_default).and_return(nil)
        allow(resolver).to receive(:resolve_env).and_return('ghp_env_token')
      end

      it 'returns the env token' do
        expect(resolver.resolve_default[:token]).to eq('ghp_env_token')
      end

      it 'sets source to :env' do
        expect(resolver.resolve_default[:source]).to eq(:env)
      end
    end

    context 'when no token source is available' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_default).and_return(nil)
        allow(resolver).to receive(:resolve_env).and_return(nil)
      end

      it 'returns nil' do
        expect(resolver.resolve_default).to be_nil
      end
    end
  end

  # ---- resolve_all ----

  describe '.resolve_all' do
    context 'when gh CLI returns accounts and env has a different token' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_all).and_return([
                                                                     { token: 'ghp_cli1', source: :gh_cli,
                                                                       qualifier: 'user1', default: true }
                                                                   ])
        allow(resolver).to receive(:resolve_env).and_return('ghp_env_extra')
      end

      it 'appends the env token as non-default' do
        result = resolver.resolve_all
        expect(result.length).to eq(2)
        expect(result.last[:token]).to eq('ghp_env_extra')
        expect(result.last[:default]).to be false
      end
    end

    context 'when gh CLI returns accounts and env duplicates one' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_all).and_return([
                                                                     { token: 'ghp_same', source: :gh_cli,
                                                                       qualifier: 'user1', default: true }
                                                                   ])
        allow(resolver).to receive(:resolve_env).and_return('ghp_same')
      end

      it 'does not duplicate the token' do
        result = resolver.resolve_all
        expect(result.length).to eq(1)
      end
    end

    context 'when gh CLI returns nothing and env is set' do
      before do
        allow(resolver).to receive(:resolve_gh_cli_all).and_return([])
        allow(resolver).to receive(:resolve_env).and_return('ghp_only_env')
      end

      it 'returns env token as default' do
        result = resolver.resolve_all
        expect(result.length).to eq(1)
        expect(result.first[:default]).to be true
      end
    end
  end
end
