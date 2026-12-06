# frozen_string_literal: true

require 'thor'

module Hacsler
  # Command line: hacsler install|outdated|audit|init|list|version
  class CLI < Thor
    def self.exit_on_failure? = true

    class_option :packages, aliases: '-p', desc: 'Path to packages.yml'

    desc 'install [CONFIG_DIR]', 'Install or update packages (up-to-date ones are skipped)'
    option :force, type: :boolean, aliases: '-f', desc: 'Reinstall everything, even up-to-date packages'
    def install(config_dir = nil)
      exit Commands::Install.new(**context(config_dir), force: options[:force]).call
    end

    desc 'outdated [CONFIG_DIR]', 'Compare installed versions with the latest releases'
    def outdated(config_dir = nil)
      exit Commands::Outdated.new(**context(config_dir)).call
    end

    desc 'audit [CONFIG_DIR]', 'Security audit: bandit, pip-audit, trivy'
    option :compose, aliases: '-c',
                     desc: 'Compose file (default: $HACSLER_COMPOSE, settings file, or compose.yaml / compose.yml / ' \
                           'docker-compose.yaml / docker-compose.yml next to the config dir)'
    option :only, type: :array, desc: "Run only these tools (#{Commands::Audit::TOOLS.join(', ')})"
    option :skip, type: :array, desc: 'Skip these tools'
    option :details, type: :boolean, desc: 'Also print every finding: tool, integration, rule, severity, location'
    def audit(config_dir = nil)
      dir = resolve_config_dir(config_dir)
      sources = Audit::Sources.new(config_dir: dir, compose_file: settings.compose(options[:compose], dir))
      exit Commands::Audit.new(sources: sources, ui: Ui.new, **audit_options).call
    rescue Error => e
      raise Thor::Error, e.message
    end

    desc 'init CONFIG_DIR', 'Remember the Home Assistant config dir in the settings file'
    def init(config_dir)
      settings.save_config_dir(config_dir)
      Ui.new.success("Saved #{File.expand_path(config_dir)} to #{settings.path}")
    rescue Error => e
      raise Thor::Error, e.message
    end

    desc 'list', 'Show what packages.yml describes'
    def list
      Ui.new.table(%w[Kind Repository Name], catalog.packages.map { |pkg| [pkg.kind, pkg.repo, pkg.name] })
    end

    desc 'version', 'Print the version'
    def version
      say VERSION
    end
    map %w[-v --version] => :version

    private

    def context(config_dir)
      { config_dir: resolve_config_dir(config_dir), packages: catalog.packages, github: Github.new, ui: Ui.new }
    end

    def catalog = Catalog.new(settings.packages(options[:packages]))

    def settings = @settings ||= Settings.new

    def audit_options
      { only: options.fetch(:only, []), skip: options.fetch(:skip, []), details: options[:details] }
    end

    def resolve_config_dir(argument)
      settings.config_dir(argument)
    rescue Error => e
      raise Thor::Error, e.message
    end
  end
end
