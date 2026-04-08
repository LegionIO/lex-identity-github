# frozen_string_literal: true

require 'legion/extensions/identity/github/version'
require 'legion/extensions/identity/github/settings'
require 'legion/extensions/identity/github/identity'

module Legion
  module Extensions
    module Identity
      module Github
        extend Legion::Extensions::Core if Legion::Extensions.const_defined?(:Core, false)

        def self.identity_provider? = true
        def self.remote_invocable?  = false

        def self.provider_name = Identity.provider_name
        def self.provider_type = Identity.provider_type
        def self.facing        = Identity.facing
      end
    end
  end
end
