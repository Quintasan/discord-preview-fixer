# frozen_string_literal: true

require_relative 'handler_support'
require_relative 'service'
require_relative 'service_settings'

# Handles the /services slash command: lists services and toggles them for
# allowlisted Discord users, persisting each change.
class ServiceCommands
  include HandlerSupport

  def self.register(bot, &)
    bot.register_application_command(:services, 'Manage link services') do |cmd|
      register_toggle(cmd, :disable, 'Disable a link service', 'Service to disable')
      register_toggle(cmd, :enable, 'Enable a link service', 'Service to enable')
      cmd.subcommand(:list, 'List link services and their status')
    end
    subscribe_subcommands(bot, &)
  end

  def self.register_toggle(cmd, subcommand, description, label)
    cmd.subcommand(subcommand, description) do |sub|
      sub.string(:service, label, required: true, choices: service_choices)
    end
  end

  def self.subscribe_subcommands(bot, &)
    handler = bot.application_command(:services)
    %i[disable enable list].each do |subcommand|
      handler.subcommand(subcommand, &)
    end
  end

  def self.service_choices
    Service.names.to_h { |name| [name, name] }
  end
  private_class_method :register_toggle, :subscribe_subcommands, :service_choices

  def initialize(logger:, sentry:, admin_ids: [])
    @logger = logger
    @sentry = sentry
    @admin_ids = admin_ids
    @mutex = Mutex.new
  end

  def on_command(event)
    guard('services') do
      handle_command(event)
    end
  end

  private

  def handle_command(event)
    return respond_ephemeral(event, 'You are not allowed to manage services.') unless authorized?(event)

    case event.subcommand
    when :disable then toggle_service(event, enable: false)
    when :enable then toggle_service(event, enable: true)
    when :list then respond_ephemeral(event, service_status)
    else respond_ephemeral(event, 'Unknown subcommand.')
    end
  end

  def authorized?(event)
    allowed = @admin_ids.include?(event.user.id)
    @logger.warn('Unauthorized services command', user_id: event.user.id) unless allowed
    allowed
  end

  def toggle_service(event, enable:)
    name = event.options['service'].to_s.strip.downcase
    return respond_ephemeral(event, 'Missing service name.') if name.empty?

    enable ? ServiceSettings.enable(name) : ServiceSettings.disable(name)
    @logger.info('Toggled service', service: name, enabled: enable, user_id: event.user.id)
    respond_ephemeral(event, "#{enable ? 'Enabled' : 'Disabled'} #{name}.")
  rescue ArgumentError => e
    respond_ephemeral(event, e.message)
  end

  def service_status
    disabled = Service.disabled
    Service.names.map { |name| "#{name}: #{disabled.include?(name) ? 'disabled' : 'enabled'}" }.join("\n")
  end

  def respond_ephemeral(event, content)
    event.respond(content: content, ephemeral: true)
  rescue StandardError => e
    report_error('Failed to respond to services command', e)
  end
end
