# frozen_string_literal: true

require 'fileutils'
require 'minitar'
require 'stringio'
require 'zlib'

module Hacsler
  class Tarball
    def initialize(bytes)
      @files = read(bytes)
    end

    def extract_dir(inner, dest)
      prefix = "#{inner}/"
      selected = @files.select { |path, _| path.start_with?(prefix) }
      raise Error, "#{prefix} not found in the archive" if selected.empty?

      FileUtils.rm_rf(dest)
      selected.each { |path, data| write(File.join(dest, path.delete_prefix(prefix)), data) }
    end

    def find_file(name)
      path = @files.keys.select { |key| File.basename(key) == name }.min_by { |key| key.count('/') }
      path ? @files[path] : raise(Error, "#{name} not found in the archive")
    end

    private

    def read(bytes)
      files = {}
      Minitar::Reader.open(Zlib::GzipReader.new(StringIO.new(bytes))) do |reader|
        reader.each_entry { |entry| store(files, entry) }
      end
      files
    end

    def store(files, entry)
      return unless entry.file?

      path = entry.full_name.split('/', 2).last
      files[path] = entry.read.to_s unless path.split('/').include?('..')
    end

    def write(path, data)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, data)
    end
  end
end
