# frozen_string_literal: true

require 'minitar'
require 'stringio'
require 'zlib'

module Hacsler
  # A GitHub source .tar.gz. Paths exclude the root "owner-repo-sha/" folder.
  class Tarball < Archive
    private

    def read(bytes)
      Minitar::Reader.open(Zlib::GzipReader.new(StringIO.new(bytes))) do |reader|
        reader.each_entry { |entry| store(entry.full_name.split('/', 2).last.to_s, entry.read.to_s) if entry.file? }
      end
    end
  end
end
