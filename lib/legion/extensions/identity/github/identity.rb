# frozen_string_literal: true

require 'net/http'
require 'json'
require 'base64'
require 'openssl'

module Legion
  module Extensions
    module Identity
      module Github
        module Identity
          extend self

          def provider_name  = :github
          def provider_type  = :service
          def facing         = :machine
          def priority       = 70
          def trust_weight   = 50
          def capabilities   = %i[credentials outbound_auth]

          def resolve(canonical_name: nil) # rubocop:disable Lint/UnusedMethodArgument
            cfg = Github.settings
            return nil unless cfg[:app_id] && cfg[:private_key]

            {
              canonical_name: normalize("github-app-#{cfg[:app_id]}"),
              kind:           :machine,
              source:         :github,
              persistent:     true,
              groups:         [],
              metadata:       { app_id: cfg[:app_id], installation_id: cfg[:installation_id] }
            }
          end

          def provide_token
            cfg = Github.settings
            return nil unless cfg[:app_id] && cfg[:private_key] && cfg[:installation_id]

            app_jwt = generate_jwt(app_id: cfg[:app_id], private_key: cfg[:private_key])
            return nil unless app_jwt

            response = create_installation_token(jwt: app_jwt, installation_id: cfg[:installation_id],
                                                 api_url: cfg[:api_url])
            return nil unless response

            build_lease(
              provider:   :github,
              credential: response[:token],
              expires_at: ::Time.parse(response[:expires_at]),
              renewable:  false,
              issued_at:  ::Time.now,
              metadata:   { permissions: response[:permissions], installation_id: cfg[:installation_id] }
            )
          rescue StandardError => e
            warn_log("provide_token failed: #{e.message}")
            nil
          end

          def normalize(value)
            value.to_s.downcase.strip.gsub(/[^a-z0-9_-]/, '_')
          end

          private

          def generate_jwt(app_id:, private_key:)
            pem = resolve_private_key(private_key)
            return nil unless pem

            rsa_key = ::OpenSSL::PKey::RSA.new(pem)
            now     = ::Time.now.to_i
            payload = {
              iat: now - 60,
              exp: now + (10 * 60),
              iss: app_id.to_s
            }

            require 'jwt'
            ::JWT.encode(payload, rsa_key, 'RS256')
          rescue ::OpenSSL::PKey::RSAError, ::JWT::EncodeError => e
            warn_log("generate_jwt failed: #{e.message}")
            nil
          end

          def create_installation_token(jwt:, installation_id:, api_url: 'https://api.github.com')
            uri  = ::URI.parse("#{api_url}/app/installations/#{installation_id}/access_tokens")
            http = ::Net::HTTP.new(uri.host, uri.port)
            http.use_ssl = uri.scheme == 'https'

            request = ::Net::HTTP::Post.new(uri.path)
            request['Authorization'] = "Bearer #{jwt}"
            request['Accept']        = 'application/vnd.github+json'
            request['X-GitHub-Api-Version'] = '2022-11-28'

            response = http.request(request)
            return nil unless response.is_a?(::Net::HTTPSuccess)

            parsed = ::JSON.parse(response.body, symbolize_names: true)
            parsed[:token] ? parsed : nil
          rescue ::StandardError => e
            warn_log("create_installation_token failed: #{e.message}")
            nil
          end

          def resolve_private_key(private_key)
            return nil if private_key.nil? || private_key.to_s.strip.empty?

            key = private_key.to_s.strip
            if key.start_with?('-----BEGIN')
              key
            elsif ::File.exist?(key)
              ::File.read(key)
            end
          end

          def build_lease(**attrs)
            return Legion::Identity::Lease.new(**attrs) if defined?(Legion::Identity::Lease)

            attrs
          end

          def warn_log(msg)
            Legion::Logging.warn(msg) if defined?(Legion::Logging) # rubocop:disable Legion/HelperMigration/DirectLogging, Legion/HelperMigration/LoggingGuard
          end

          private_class_method :generate_jwt, :create_installation_token, :resolve_private_key,
                               :build_lease, :warn_log
        end
      end
    end
  end
end
