# frozen_string_literal: true

module Legion
  module Extensions
    module Identity
      module Github
        module Helpers
          module TokenResolver
            module_function

            def resolve_default
              default = resolve_gh_cli_default
              return default if default

              env_token = resolve_env
              return { token: env_token, source: :env, qualifier: nil, default: true } if env_token

              nil
            end

            def resolve_all
              accounts = resolve_gh_cli_all
              env = resolve_env
              accounts << { token: env, source: :env, qualifier: nil, default: accounts.empty? } if env && accounts.none? { |a| a[:token] == env }
              accounts
            end

            def resolve_env
              ENV.fetch('GITHUB_TOKEN', nil) || ENV.fetch('GH_TOKEN', nil) || ENV.fetch('GITHUB_PERSONAL_ACCESS_TOKEN', nil)
            end

            def resolve_gh_cli_default
              token = `gh auth token 2>/dev/null`.strip
              return nil if token.empty? || !$CHILD_STATUS&.success?

              { token: token, source: :gh_cli, qualifier: nil, default: true }
            rescue StandardError => _e
              nil
            end

            def resolve_gh_cli_all
              output = `gh auth status 2>&1`
              return [] unless $CHILD_STATUS&.success?

              parse_gh_auth_status(output)
            rescue StandardError => _e
              []
            end

            def parse_gh_auth_status(output)
              accounts = []
              current_account = nil

              output.each_line do |line|
                if line.match?(/Logged in to .+ account (\S+)/)
                  username = line.match(/account (\S+)/)[1]
                  current_account = { qualifier: username, source: :gh_cli }
                elsif current_account && line.include?('Active account: true')
                  current_account[:default] = true
                elsif current_account && line.include?('Active account: false')
                  current_account[:default] = false
                elsif current_account && line.include?('Token:')
                  token = `gh auth token --user #{current_account[:qualifier]} 2>/dev/null`.strip
                  current_account[:token] = token unless token.empty?
                  accounts << current_account if current_account[:token]
                  current_account = nil
                end
              end
              accounts
            end
          end
        end
      end
    end
  end
end
