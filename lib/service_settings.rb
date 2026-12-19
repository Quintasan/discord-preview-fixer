# frozen_string_literal: true

require_relative 'service'
require_relative 'setting'

# Coordinates the in-memory Service disabled set with its persisted state. A
# stored set is authoritative on load; DISABLED_SERVICES only seeds a fresh
# database before the first slash-command toggle has been persisted.
class ServiceSettings
  KEY = 'disabled_services'

  class << self
    def load(env_names)
      stored = Setting.fetch(KEY)
      Service.disable(*(stored.nil? ? env_names : stored.split(',')))
    end

    def disable(name)
      Service.disable(*(Service.disabled + [name]))
      persist
    end

    def enable(name)
      Service.enable(name)
      persist
    end

    private

    def persist
      Setting.store(KEY, Service.disabled.sort.join(','))
    end
  end
end
