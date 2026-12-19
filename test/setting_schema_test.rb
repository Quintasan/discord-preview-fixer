# frozen_string_literal: true

require_relative 'test_helper'

class SettingSchemaTest < Minitest::Test
  def test_installs_the_settings_table
    db = Sequel.sqlite

    SettingSchema.install(db)

    assert_equal %i[key value], db.schema(:settings).map(&:first)
  end

  def test_enforces_a_unique_key
    db = Sequel.sqlite
    SettingSchema.install(db)
    db[:settings].insert(key: 'k', value: 'v')

    assert_raises(Sequel::UniqueConstraintViolation) do
      db[:settings].insert(key: 'k', value: 'v2')
    end
  end

  def test_install_is_idempotent
    db = Sequel.sqlite

    SettingSchema.install(db)
    SettingSchema.install(db)

    assert_empty db[:settings]
  end
end
