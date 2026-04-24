# frozen_string_literal: true

module Legion
  module Extensions
    module Identity
      module Github
        module Identity
          module_function

          def provider_name  = :github
          def provider_type  = :profile
          def priority       = 0
          def trust_weight   = 80
          def trust_level    = :authenticated
          def capabilities   = %i[profile credential interactive]

          def resolve
            token = Helpers::TokenResolver.resolve_default
            return nil unless token

            profile = Helpers::ApiClient.fetch_user(token[:token])
            return nil unless profile

            {
              kind:              :human,
              source:            :github,
              provider_identity: profile[:login],
              profile:           profile,
              default:           true
            }
          end

          def resolve_all
            accounts = Helpers::AccountDiscovery.discover_all
            accounts.filter_map do |account|
              profile = Helpers::ApiClient.fetch_user(account[:token])
              next unless profile

              {
                kind:              account[:kind] || :human,
                source:            :github,
                provider_identity: profile[:login],
                profile:           profile,
                default:           account[:default],
                account_type:      account[:account_type] || 'primary',
                qualifier:         profile[:login]
              }
            end
          end

          # rubocop:disable ThreadSafety/ClassInstanceVariable
          def resolve_qualifier(context)
            return nil unless defined?(@org_map) && @org_map

            if context[:org]
              @org_map[context[:org]]
            elsif context[:repo]
              org = context[:repo].split('/', 2).first
              @org_map[org]
            elsif context[:url]
              match = context[:url].match(%r{github\.com/([^/]+)/})
              @org_map[match[1]] if match
            end
          end

          def build_org_map(accounts)
            @org_map = {}
            accounts.each do |account|
              orgs = begin
                Helpers::ApiClient.fetch_orgs(account[:token])
              rescue StandardError => _e
                []
              end
              orgs.each { |org| @org_map[org[:login]] = account[:qualifier] || account[:provider_identity] }
            end
            @org_map
          end
          # rubocop:enable ThreadSafety/ClassInstanceVariable

          def normalize(val)
            val.to_s.downcase.strip.gsub(/[^a-z0-9_-]/, '')
          end
        end
      end
    end
  end
end
