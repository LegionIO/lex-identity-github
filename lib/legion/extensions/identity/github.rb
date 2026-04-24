# frozen_string_literal: true

require_relative 'github/version'
require_relative 'github/helpers/token_resolver'
require_relative 'github/helpers/api_client'
require_relative 'github/helpers/account_discovery'
require_relative 'github/identity'

module Legion
  module Extensions
    module Identity
      module Github
        extend Legion::Extensions::Core if Legion::Extensions.const_defined?(:Core, false)

        def self.identity_provider? = true
        def self.remote_invocable?  = false
      end
    end
  end
end

if defined?(Legion::Identity::Resolver)
  Legion::Identity::Resolver.register(Legion::Extensions::Identity::Github::Identity)
elsif defined?(Legion::Identity) && Legion::Identity.respond_to?(:pending_registrations)
  Legion::Identity.pending_registrations << Legion::Extensions::Identity::Github::Identity
end
