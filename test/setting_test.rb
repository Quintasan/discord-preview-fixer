# frozen_string_literal: true

require_relative 'test_helper'

class SettingTest < Minitest::Test
  def setup
    Setting.dataset.destroy
  end

  def test_fetch_returns_nil_for_unknown_key
    assert_nil Setting.fetch('missing')
  end

  def test_store_then_fetch
    Setting.store('disabled_services', 'reddit')

    assert_equal 'reddit', Setting.fetch('disabled_services')
  end

  def test_store_overwrites_existing_value
    Setting.store('disabled_services', 'reddit')
    Setting.store('disabled_services', 'pixiv')

    assert_equal 'pixiv', Setting.fetch('disabled_services')
  end
end
