#! /usr/bin/env ruby
# frozen_string_literal: true

require 'bundler/setup'
Bundler.require(:default)
require_relative 'lib/sentry'
require_relative 'lib/services'
require_relative 'lib/link_fixer'
require_relative 'lib/health'
require_relative 'lib/message'
require_relative 'lib/service_settings'
require_relative 'lib/pruner'
require_relative 'lib/handlers'

ServiceSettings.load(ENV.fetch('DISABLED_SERVICES', '').split(','))

# discordrb's :all asks for the privileged server_members and server_presences
# intents, which this bot never uses and which a self-hosted app would have to
# enable in the portal or be refused by the gateway (close code 4014). The gem
# also has no constant for MESSAGE_CONTENT (1 << 15), which Discord requires
# before it sends the text of a server message.
INTENTS = Discordrb::INTENTS.values_at(:servers, :server_messages, :direct_messages).reduce(:|) | (1 << 15)

BOT = Discordrb::Bot.new(token: ENV.fetch('DISCORD_PREVIEW_FIXER_TOKEN'), intents: INTENTS)

SemanticLogger.application = 'Discord Preview Fixer'
SemanticLogger.environment = ENV.fetch('SENTRY_ENVIRONMENT', nil)
SemanticLogger.add_appender(io: $stdout, formatter: :json)
LOGGER = SemanticLogger['bot']

RETENTION_SECONDS = Integer(ENV.fetch('RETENTION_DAYS', 30)) * 24 * 60 * 60
# Hourly keeps the stale set at about PRUNE_INTERVAL / RETENTION_SECONDS of the
# window, which is what makes the created_at index pay off: the pass never scans
# more than a small slice of the table, however large the table gets.
PRUNE_INTERVAL = 60 * 60

ADMIN_IDS = ENV.fetch('ADMIN_USER_IDS', '').split(',').filter_map do |token|
  token = token.strip
  Integer(token, 10) unless token.empty?
end.freeze

HANDLERS = Handlers.new(
  logger: LOGGER,
  sentry: Sentry,
  retention_seconds: RETENTION_SECONDS,
  admin_ids: ADMIN_IDS
)

SERVICE_CHOICES = Service.names.to_h { |name| [name, name] }.freeze

BOT.register_application_command(:services, 'Manage link services') do |cmd|
  cmd.subcommand(:disable, 'Disable a link service') do |sub|
    sub.string(:service, 'Service to disable', required: true, choices: SERVICE_CHOICES)
  end
  cmd.subcommand(:enable, 'Enable a link service') do |sub|
    sub.string(:service, 'Service to enable', required: true, choices: SERVICE_CHOICES)
  end
  cmd.subcommand(:list, 'List link services and their status')
end

BOT.application_command(:services) do |event|
  HANDLERS.on_services_command(event)
end

# Bot#stop raises when the gateway never handshaked, because closing an unopened
# socket sends a close frame that has nowhere to go. A failed stop must still end
# the process: only a process that exits is replaced by the restart policy.
def stop_bot
  BOT.stop
rescue StandardError => e
  LOGGER.error('Failed to stop the bot; exiting', error: e.message)
  exit!(1)
end

BOT.message(contains: LinkFixer::HTTP_REGEX) do |event|
  HANDLERS.on_message(event)
end

BOT.message_edit do |event|
  HANDLERS.on_message_edit(event)
end

BOT.message_delete do |event|
  HANDLERS.on_message_delete(event)
end

LOGGER.info('Starting Discord Preview Fixer')
LOGGER.info('Supported services', services: Service.enabled.map(&:name))

# The DB only drops a record when the original message's deletion is observed,
# so anything older than the retention window is forgotten in case the bot was
# offline. Forgetting never touches Discord, so it needs no gateway connection.
Thread.new do
  loop do
    count = Pruner.run(older_than: Time.now - RETENTION_SECONDS)
    LOGGER.info('Forgot stale message records', count:) if count.positive?
    sleep PRUNE_INTERVAL
  rescue StandardError => e
    LOGGER.error('Failed to prune stale message records', error: e.message)
    sleep PRUNE_INTERVAL
  end
end

# Discordrb reconnects on its own, but a process that stays disconnected is
# still "running" as far as the container runtime is concerned. Stop the bot
# so the restart policy can replace it.
WATCHDOG_GRACE = Integer(ENV.fetch('WATCHDOG_GRACE_SECONDS', 300))
WATCHDOG_INTERVAL = 15

Thread.new do
  disconnected_since = nil
  loop do
    if BOT.connected?
      disconnected_since = nil
    else
      disconnected_since ||= Time.now
      if Time.now - disconnected_since >= WATCHDOG_GRACE
        LOGGER.error('Bot disconnected too long; shutting down for restart')
        stop_bot
        break
      end
    end
    sleep WATCHDOG_INTERVAL
  end
rescue StandardError => e
  LOGGER.error('Watchdog failed', error: e.message)
end

health_server = begin
  HealthServer.start(bot: BOT, logger: LOGGER)
rescue StandardError => e
  LOGGER.warn('Failed to start health server', error: e.message)
  nil
end

# Trap handlers run in a restricted context, so only flip a flag there and let
# a normal thread stop the bot and run the ensure block below.
shutdown = false
trap('INT') { shutdown = true }
trap('TERM') { shutdown = true }

Thread.new do
  sleep 0.5 until shutdown
  LOGGER.info('Shutting down')
  stop_bot
end

begin
  BOT.run unless shutdown
ensure
  health_server&.stop
  DB.disconnect
end
