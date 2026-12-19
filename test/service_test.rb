# frozen_string_literal: true

require_relative 'test_helper'

class ServiceTest < Minitest::Test
  def teardown
    Service.disable
  end

  def test_fix_link_does_not_mutate_original_uri
    uri = URI.parse('https://twitter.com/user/status/123')
    original_host = uri.host.dup

    Service.subclasses.lazy.filter_map { |k| k.fix_link(uri) }.first

    assert_equal original_host, uri.host
  end

  def test_fix_link_returns_nil_for_unsupported_uri
    uri = URI.parse('https://example.com/page')

    result = Service.subclasses.lazy.filter_map { |k| k.fix_link(uri) }.first

    assert_nil result
  end

  def test_fix_link_returns_nil_for_a_uri_without_a_host
    assert_nil Reddit.fix_link(URI.parse('https:foo'))
  end

  def test_twitter_fix_link_returns_nil_for_a_uri_without_a_path
    assert_nil Twitter.fix_link(URI.parse('https:foo'))
  end

  def test_subclasses_can_override_rewrite
    assert_equal 'https://override.example/path',
                 override_service.fix_link(URI.parse('https://override.invalid/path?tracking=1'))
  end

  def test_enabled_defaults_to_all_subclasses
    assert_equal Service.subclasses, Service.enabled
  end

  def test_disable_removes_named_service_from_enabled
    Service.disable('reddit')

    refute_includes Service.enabled, Reddit
    assert_includes Service.enabled, Twitter
  end

  def test_disable_normalizes_case_and_whitespace_and_ignores_blanks
    Service.disable(' ', ' Reddit ', '', 'TikTok')

    refute_includes Service.enabled, Reddit
    refute_includes Service.enabled, Tiktok
    assert_includes Service.enabled, Twitter
  end

  def test_disable_preserves_enabled_order
    Service.disable('twitter')

    assert_equal Service.subclasses - [Twitter], Service.enabled
  end

  def test_disable_unknown_name_raises_and_preserves_previous_state
    Service.disable('reddit')

    error = assert_raises(ArgumentError) { Service.disable('reddit', 'typo') }

    assert_match(/typo/, error.message)
    refute_includes Service.enabled, Reddit
  end

  def test_disable_with_no_names_reenables_all_services
    Service.disable('reddit')

    Service.disable

    assert_equal Service.subclasses, Service.enabled
  end

  def test_disable_deduplicates_names
    Service.disable('Reddit', 'reddit')

    assert_equal %w[reddit], Service.disabled
  end

  def test_enable_removes_named_service_from_disabled
    Service.disable('reddit', 'tiktok')

    Service.enable('reddit')

    assert_equal %w[tiktok], Service.disabled
    assert_includes Service.enabled, Reddit
    refute_includes Service.enabled, Tiktok
  end

  def test_enable_normalizes_case_and_whitespace
    Service.disable('reddit')

    Service.enable(' REDDIT ')

    assert_empty Service.disabled
  end

  def test_enable_unknown_name_raises_and_preserves_previous_state
    Service.disable('reddit')

    error = assert_raises(ArgumentError) { Service.enable('reddit', 'typo') }

    assert_match(/typo/, error.message)
    assert_equal %w[reddit], Service.disabled
  end

  def test_enable_with_no_names_leaves_state_unchanged
    Service.disable('reddit')

    Service.enable

    assert_equal %w[reddit], Service.disabled
  end

  def test_names_lists_known_services_sorted
    assert_equal %w[amiami instagram pixiv reddit tiktok twitter], Service.names
  end

  private

  def override_service
    Class.new(Service) do
      const_set(:HOST_REGEX, /\Aoverride\.invalid\z/)
      const_set(:REPLACEMENT_HOST, 'override.example')

      def self.rewrite(uri)
        rewritten = super
        rewritten.query = nil
        rewritten
      end
    end
  end
end
