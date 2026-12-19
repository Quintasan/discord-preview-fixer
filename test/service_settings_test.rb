# frozen_string_literal: true

require_relative 'test_helper'

class ServiceSettingsTest < Minitest::Test
  def setup
    Setting.dataset.destroy
    Service.disable
  end

  def teardown
    Setting.dataset.destroy
    Service.disable
  end

  def test_load_seeds_from_env_when_nothing_is_stored
    ServiceSettings.load(%w[reddit])

    assert_equal %w[reddit], Service.disabled
    assert_nil Setting.fetch(ServiceSettings::KEY)
  end

  def test_load_uses_stored_state_instead_of_env
    Setting.store(ServiceSettings::KEY, 'pixiv,tiktok')

    ServiceSettings.load(%w[reddit])

    assert_equal %w[pixiv tiktok], Service.disabled
  end

  def test_load_treats_a_stored_empty_value_as_all_enabled
    Setting.store(ServiceSettings::KEY, '')

    ServiceSettings.load(%w[reddit])

    assert_empty Service.disabled
    assert_equal Service.subclasses, Service.enabled
  end

  def test_load_rejects_unknown_env_names
    assert_raises(ArgumentError) { ServiceSettings.load(%w[typo]) }
  end

  def test_disable_adds_to_the_disabled_set_and_persists
    Service.disable('reddit')

    ServiceSettings.disable('pixiv')

    assert_equal %w[reddit pixiv], Service.disabled
    assert_equal 'pixiv,reddit', Setting.fetch(ServiceSettings::KEY)
  end

  def test_disable_rejects_unknown_names_without_persisting
    assert_raises(ArgumentError) { ServiceSettings.disable('typo') }

    assert_empty Service.disabled
    assert_nil Setting.fetch(ServiceSettings::KEY)
  end

  def test_enable_removes_from_the_disabled_set_and_persists
    Service.disable('reddit', 'pixiv')

    ServiceSettings.enable('reddit')

    assert_equal %w[pixiv], Service.disabled
    assert_equal 'pixiv', Setting.fetch(ServiceSettings::KEY)
  end

  def test_enable_persists_an_empty_set_that_overrides_env_on_reload
    Service.disable('reddit')
    ServiceSettings.enable('reddit')

    ServiceSettings.load(%w[reddit])

    assert_empty Service.disabled
  end

  def test_reload_uses_persisted_toggle
    ServiceSettings.disable('reddit')

    Service.disable
    ServiceSettings.load(%w[tiktok])

    assert_equal %w[reddit], Service.disabled
  end
end
