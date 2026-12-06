# frozen_string_literal: true

require 'time'
require 'yaml'

module Hacsler
  class Lockfile
    FILENAME = '.hacsler.lock.yml'

    def initialize(config_dir)
      @path = File.join(config_dir, FILENAME)
      @entries = File.exist?(@path) ? YAML.safe_load_file(@path) || {} : {}
    end

    def version(package)
      @entries.dig(package.repo, 'version')
    end

    def record(package, version)
      @entries[package.repo] = { 'kind' => package.kind.to_s, 'name' => package.name,
                                 'version' => version, 'installed_at' => Time.now.utc.iso8601 }
    end

    def save
      File.write(@path, YAML.dump(@entries.sort.to_h))
    end
  end
end
