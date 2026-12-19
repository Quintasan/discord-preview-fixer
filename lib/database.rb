# frozen_string_literal: true

require 'sequel'
require_relative 'message_schema'
require_relative 'setting_schema'

DB = Sequel.sqlite(ENV.fetch('DB_PATH', 'messages.db'))
DB.run('PRAGMA journal_mode=WAL')
DB.run('PRAGMA busy_timeout=5000')
MessageSchema.install(DB)
SettingSchema.install(DB)
