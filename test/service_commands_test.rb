# frozen_string_literal: true

require_relative 'test_helper'
require 'discordrb'
require 'service_commands'

class ServiceCommandsTest < Minitest::Test
  class FakeCommandBuilder
    attr_reader :subcommands

    def initialize
      @subcommands = {}
    end

    def subcommand(name, description)
      builder = FakeSubcommandBuilder.new
      yield builder if block_given?
      @subcommands[name] = { description: description, options: builder.options }
    end
  end

  class FakeSubcommandBuilder
    attr_reader :options

    def initialize
      @options = {}
    end

    def string(name, description, required: false, choices: nil)
      @options[name] = { description:, required:, choices: }
    end
  end

  class FakeServicesBot
    attr_reader :registered_command, :handler

    def register_application_command(name, description)
      builder = FakeCommandBuilder.new
      yield builder
      @registered_command = { name: name, description: description, subcommands: builder.subcommands }
    end

    def application_command(_name)
      @handler = Discordrb::Events::ApplicationCommandEventHandler.new({}, nil)
    end
  end

  FakeUser = Struct.new(:id)

  def test_registers_services_command_with_subcommands_and_choices
    bot = FakeServicesBot.new

    ServiceCommands.register(bot) { |_event| nil }

    command = bot.registered_command

    assert_equal :services, command[:name]
    assert_equal %i[disable enable list], command[:subcommands].keys
    assert_equal Service.names.to_h { |name| [name, name] },
                 command[:subcommands][:disable][:options][:service][:choices]
  end

  def test_dispatches_each_subcommand_to_the_handler
    %i[disable enable list].each do |subcommand|
      bot = FakeServicesBot.new
      received = nil
      ServiceCommands.register(bot) { |event| received = event }
      event = application_command_event(subcommand)

      bot.handler.call(event)

      assert_same event, received, "subcommand #{subcommand} was not dispatched"
    end
  end

  private

  def application_command_event(subcommand)
    user = FakeUser.new(42)
    bot = Object.new
    bot.define_singleton_method(:ensure_user) { |_data| user }

    Discordrb::Events::ApplicationCommandEvent.new(event_data(subcommand), bot)
  end

  def event_data(subcommand)
    {
      'id' => '1', 'application_id' => '2', 'type' => Discordrb::Interaction::TYPES[:command],
      'channel_id' => '3', 'token' => 'token',
      'data' => command_data(subcommand),
      'user' => { 'id' => '42', 'username' => 'tester', 'discriminator' => '0', 'avatar' => nil }
    }
  end

  def command_data(subcommand)
    {
      'id' => '4', 'name' => 'services', 'type' => 1,
      'options' => [{ 'type' => 1, 'name' => subcommand.to_s, 'options' => [] }]
    }
  end
end
