# frozen_string_literal: true

require 'fileutils'

module Hacsler
  # In-memory archive: { 'path/inside' => bytes }. Subclasses read their format in #read.
  class Archive
    def initialize(bytes)
      @files = {}
      read(bytes)
    end

    def include?(path) = @files.key?(path)

    # Copies the inner folder ('' = the whole archive) to dest (dest is recreated).
    def extract_dir(inner, dest)
      prefix = inner.empty? ? '' : "#{inner}/"
      selected = @files.select { |path, _| path.start_with?(prefix) }
      raise Error, "#{prefix.empty? ? 'files' : prefix} not found in the archive" if selected.empty?

      FileUtils.rm_rf(dest)
      selected.each { |path, data| write(File.join(dest, path.delete_prefix(prefix)), data) }
    end

    # File with this name; if several match, the one closest to the archive root.
    def find_file(name)
      path = @files.keys.select { |key| File.basename(key) == name }.min_by { |key| key.count('/') }
      path ? @files[path] : raise(Error, "#{name} not found in the archive")
    end

    private

    def read(_bytes) = raise(NotImplementedError)

    # Skips paths that would escape the destination.
    def store(path, data)
      @files[path] = data unless path.empty? || path.start_with?('/') || path.split('/').include?('..')
    end

    def write(path, data)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, data)
    end
  end
end
