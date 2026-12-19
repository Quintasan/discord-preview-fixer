# frozen_string_literal: true

class Service
  @disabled_names = nil

  # Disables the named services (case- and whitespace-insensitive; blank tokens
  # are ignored). Every name is validated before the set is replaced, so an
  # invalid call raises without changing the previous state. Calling with no
  # names re-enables every service.
  def self.disable(*names)
    normalized = names.filter_map do |name|
      name = name.to_s.strip.downcase
      name unless name.empty?
    end
    known = subclasses.filter_map { |service| service.name&.downcase }
    unknown = normalized - known
    raise ArgumentError, "Unknown service(s): #{unknown.join(', ')}" unless unknown.empty?

    @disabled_names = normalized.freeze
  end

  # Services available for dispatch, preserving subclass registration order.
  def self.enabled
    disabled = @disabled_names
    # @type var services: Array[singleton(Service)]
    services = subclasses
    services.reject { |service| service.name && disabled&.include?(service.name.downcase) }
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
end
