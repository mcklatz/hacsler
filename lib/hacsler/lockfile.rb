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

    # Files of a split card (entry + chunks, relative to www/community), nil for other packages.
    def files(package)
      @entries.dig(package.repo, 'files')
    end

    def record(package, version, files = nil)
      entry = { 'kind' => package.kind.to_s, 'name' => package.name,
                'version' => version, 'installed_at' => Time.now.utc.iso8601 }
      entry['files'] = files if files
      @entries[package.repo] = entry
    end

    def save
      File.write(@path, YAML.dump(@entries.sort.to_h))
    end
  end
end
