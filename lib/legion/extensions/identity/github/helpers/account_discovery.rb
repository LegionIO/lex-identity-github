# frozen_string_literal: true

module Legion
  module Extensions
    module Identity
      module Github
        module Helpers
          module AccountDiscovery
            module_function

            def discover_all
              human_accounts = Helpers::TokenResolver.resolve_all.map do |account|
                account.merge(kind: :human, account_type: account[:default] ? 'primary' : 'secondary')
              end

              app_accounts = discover_app_installations

              human_accounts + app_accounts
            end

            def discover_app_installations
              return [] unless defined?(Legion::Settings)

              app_config = begin
                Legion::Settings.dig(:identity, :github, :app)
              rescue StandardError => _e
                nil
              end
              return [] unless app_config.is_a?(Hash) && app_config[:app_id] && app_config[:client_id]

              # GitHub App installation tokens are managed externally.
              # This is a scaffold -- actual App auth requires JWT signing.
              []
            end
          end
        end
      end
    end
  end
end
