# frozen_string_literal: true

class Service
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
