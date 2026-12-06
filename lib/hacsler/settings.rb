# frozen_string_literal: true

require 'fileutils'
require 'yaml'

module Hacsler
  # config dir: CLI argument > $HACSLER_CONFIG > config_dir in the settings file > ./config
  # packages:   --packages   > packages in the settings file > bundled packages.yml
  # compose:    --compose    > $HACSLER_COMPOSE > compose in the settings file >
  #             first existing COMPOSE_FILES entry next to the config dir
  class Settings
    ENV_VAR = 'HACSLER_CONFIG'
    COMPOSE_ENV_VAR = 'HACSLER_COMPOSE'
    MARKER = 'configuration.yaml'
    COMPOSE_FILES = %w[compose.yaml compose.yml docker-compose.yaml docker-compose.yml].freeze

    def self.default_path(env = ENV)
      base = env.fetch('XDG_CONFIG_HOME', nil) || File.join(Dir.home, '.config')
      File.join(base, 'hacsler', 'config.yml')
    end

    attr_reader :path

    def initialize(env: ENV, path: self.class.default_path(env), cwd: Dir.pwd)
      @env = env
      @path = path
      @cwd = cwd
      @data = File.file?(path) ? YAML.safe_load_file(path) || {} : {}
    end

    def config_dir(argument = nil)
      candidates(argument).find { |dir| ha_config?(dir) } || raise(Error, not_found_message(argument))
    end

    def packages(option = nil)
      expand(option) || expand(@data['packages']) || Catalog::DEFAULT_PATH
    end

    def compose(option, config_dir)
      explicit = option || @env.fetch(COMPOSE_ENV_VAR, nil) || @data['compose']
      return expand(explicit) if explicit

      detect_compose(File.dirname(File.expand_path(config_dir, @cwd)))
    end

    def save_config_dir(dir)
      raise Error, "#{MARKER} not found in #{expand(dir)}" unless ha_config?(expand(dir))

      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, YAML.dump(@data.merge('config_dir' => expand(dir))))
    end

    private

    def candidates(argument)
      return [expand(argument)] if argument

      [expand(@env.fetch(ENV_VAR, nil)), expand(@data['config_dir']), File.join(@cwd, 'config')].compact
    end

    def detect_compose(dir)
      found = COMPOSE_FILES.map { |name| File.join(dir, name) }.find { |file| File.file?(file) }
      found || File.join(dir, COMPOSE_FILES.last)
    end

    def ha_config?(dir) = File.file?(File.join(dir, MARKER))

    def expand(dir) = dir && File.expand_path(dir, @cwd)

    def not_found_message(argument)
      return "#{MARKER} not found in #{expand(argument)}" if argument

      "Home Assistant config dir not found. Pass it as an argument, set $#{ENV_VAR}, " \
        "or save it once with: hacsler init PATH (writes #{path})"
    end
  end
end
