# frozen_string_literal: true

module Legion
  module Extensions
    module Identity
      module Github
        SETTINGS_DEFAULTS = {
          app_id:          ENV.fetch('GITHUB_APP_ID', nil),
          private_key:     ENV.fetch('GITHUB_PRIVATE_KEY', nil),
          installation_id: ENV.fetch('GITHUB_INSTALLATION_ID', nil),
          api_url:         'https://api.github.com'
        }.freeze

        def self.settings
          return SETTINGS_DEFAULTS unless defined?(Legion::Settings)

          base = Legion::Settings.dig(:identity, :github) || {}
          SETTINGS_DEFAULTS.merge(base)
        rescue StandardError => e
          Legion::Logging.debug("Github settings load failed: #{e.message}") if defined?(Legion::Logging) # rubocop:disable Legion/HelperMigration/DirectLogging, Legion/HelperMigration/LoggingGuard
          SETTINGS_DEFAULTS
        end
      end
    end
  end
end
