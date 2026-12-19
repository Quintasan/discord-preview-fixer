# frozen_string_literal: true

require 'sequel'

# Owns the settings table: a small key/value store persisted across restarts.
class SettingSchema
  class << self
    def install(db)
      # Sequel's migration DSL has no signatures.
      # steep:ignore:start
      db.create_table?(:settings) do
        String :key, primary_key: true
        String :value, null: false
      end
      # steep:ignore:end
    end
  end
end
