# frozen_string_literal: true

class Service
  @disabled_names = [].freeze # steep:ignore UnannotatedEmptyCollection

  # Disables the named services (case- and whitespace-insensitive; blank tokens
  # are ignored). Every name is validated before the set is replaced, so an
  # invalid call raises without changing the previous state. Calling with no
  # names re-enables every service.
  def self.disable(*names)
    @disabled_names = normalize_names(names).freeze
  end

  # Re-enables the named services, validating every name before changing the
  # disabled set. Calling with no names leaves the disabled set unchanged.
  def self.enable(*names)
    normalized = normalize_names(names)
    @disabled_names = (@disabled_names - normalized).freeze
  end

  # Names of the disabled services, normalized and deduplicated.
  def self.disabled
    @disabled_names.dup
  end

  # Known service names, sorted for stable command choices and listings.
  def self.names
    subclasses.filter_map(&:name).map(&:downcase).sort
  end

  # Services available for dispatch, preserving subclass registration order.
  def self.enabled
    disabled = @disabled_names
    # @type var services: Array[singleton(Service)]
    services = subclasses
    services.reject { |service| disabled.include?(service.name.to_s.downcase) }
  end

  def self.fix_link(uri)
    # A URI such as "http:" or "https:/x.com/a/status/1" is matched by the link
    # regex but parses with no host, so the host is not guaranteed to exist.
    host = uri.host
    return unless host&.match?(self::HOST_REGEX)

    rewrite(uri.dup).to_s
  end

  # Subclasses may override to adjust the path or query. The default rewrites
  # the host and leaves the rest of the URL intact.
  def self.rewrite(uri)
    uri.host = self::REPLACEMENT_HOST
    uri
  end

  def self.normalize_names(names)
    normalized = names.filter_map do |name|
      name = name.to_s.strip.downcase
      name unless name.empty?
    end.uniq
    unknown = normalized - self.names
    raise ArgumentError, "Unknown service(s): #{unknown.join(', ')}" unless unknown.empty?

    normalized
  end
  private_class_method :normalize_names
end
