# frozen_string_literal: true

require_relative 'database'

# Persists small key/value settings, such as the disabled service list.
class Setting < Sequel::Model(:settings)
  def self.fetch(key)
    row = where(key:).first
    row&.value
  end

  def self.store(key, value)
    dataset.insert_conflict(target: :key, update: { value: }).insert(key:, value:)
  end
end
