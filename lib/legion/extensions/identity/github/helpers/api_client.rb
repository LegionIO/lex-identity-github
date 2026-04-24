# frozen_string_literal: true

require 'net/http'
require 'json'
require 'uri'

module Legion
  module Extensions
    module Identity
      module Github
        module Helpers
          module ApiClient
            API_BASE = 'https://api.github.com'

            module_function

            def fetch_user(token)
              data = api_get('/user', token)
              return nil unless data.is_a?(Hash) && data['login']

              {
                login:        data['login'],
                name:         data['name'],
                email:        data['email'],
                bio:          data['bio'],
                company:      data['company'],
                location:     data['location'],
                public_repos: data['public_repos'],
                followers:    data['followers'],
                created_at:   data['created_at']
              }
            end

            def fetch_orgs(token)
              data = api_get('/user/orgs', token)
              return [] unless data.is_a?(Array)

              data.map { |o| { login: o['login'], description: o['description'] } }
            end

            def api_get(path, token)
              uri = URI("#{API_BASE}#{path}")
              http = Net::HTTP.new(uri.host, uri.port)
              http.use_ssl = true
              http.open_timeout = 3
              http.read_timeout = 5

              request = Net::HTTP::Get.new(uri)
              request['User-Agent'] = 'lex-identity-github'
              request['Accept'] = 'application/vnd.github+json'
              request['Authorization'] = "Bearer #{token}" if token

              response = http.request(request)
              ::JSON.parse(response.body)
            rescue StandardError => _e
              nil
            end
          end
        end
      end
    end
  end
end
