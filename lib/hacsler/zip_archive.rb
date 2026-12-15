# frozen_string_literal: true

require 'stringio'
require 'zip'

module Hacsler
  # A release .zip asset (HACS "zip_release" repositories ship their built files only there).
  # Paths are kept as they are in the zip.
  class ZipArchive < Archive
    private

    def read(bytes)
      Zip::InputStream.open(StringIO.new(bytes)) do |zip|
        while (entry = zip.get_next_entry)
          store(entry.name, zip.read.to_s) if entry.file?
        end
      end
    end
  end
end
