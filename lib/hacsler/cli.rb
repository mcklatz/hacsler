# frozen_string_literal: true

require 'thor'

module Hacsler
  # Command line: hacsler install|outdated|audit|list|version
  class CLI < Thor
    def self.exit_on_failure? = true

    class_option :packages, aliases: '-p', default: Catalog::DEFAULT_PATH, desc: 'Path to packages.yml'

    desc 'install CONFIG_DIR', 'Install or update packages (up-to-date ones are skipped)'
    option :force, type: :boolean, aliases: '-f', desc: 'Reinstall everything, even up-to-date packages'
    def install(config_dir)
      exit Commands::Install.new(**context(config_dir), force: options[:force]).call
    end

    desc 'outdated CONFIG_DIR', 'Compare installed versions with the latest releases'
    def outdated(config_dir)
      exit Commands::Outdated.new(**context(config_dir)).call
    end

    desc 'audit CONFIG_DIR', 'Security audit: bandit, pip-audit, trivy'
    option :compose, aliases: '-c', desc: 'docker-compose.yml (default: next to the config dir)'
    def audit(config_dir)
      check_config!(config_dir)
      compose = options[:compose] || File.join(File.dirname(File.expand_path(config_dir)), 'docker-compose.yml')
      sources = Audit::Sources.new(config_dir: config_dir, compose_file: compose)
      exit Commands::Audit.new(sources: sources, ui: Ui.new).call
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
      check_config!(config_dir)
      { config_dir: config_dir, packages: catalog.packages, github: Github.new, ui: Ui.new }
    end

    def catalog = Catalog.new(options[:packages])

    def check_config!(config_dir)
      config = File.join(config_dir, 'configuration.yaml')
      raise Thor::Error, "Not found: #{config}" unless File.file?(config)
    end
  end
end
