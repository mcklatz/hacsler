# frozen_string_literal: true

require 'fileutils'
require 'pathname'

module Hacsler
  module Installers
    # A .js card in www/community: from release assets or from the sources.
    # Bundled cards may be split into chunks (ha-sankey-chart 6.5: the entry file only re-exports
    # "./ha-sankey-chart-core-<hash>.js"). Chunks it imports ("./x.js", "../x.js", "/local/community/x.js")
    # are fetched too, the list goes to the lock file, and chunks the previous version listed there but this
    # one no longer imports are removed. Files the lock does not list (other cards) are never touched.
    class Card < Base
      SPEC = %r{(?:\./|\.\./|/local/community/)[^"'\s]+?\.m?js}
      CHUNK_REF = /(?:\bfrom|\bimport)\s*\(?\s*["'](#{SPEC.source})["']/n
      LOCAL_ROOT = '/local/community/'

      def path(package) = target('www', 'community', package.name)

      # files: what the lock recorded for this card (entry + chunks); only their existence is checked.
      # A lock written before chunks were recorded: the files are read once to find the chunks.
      def installed?(package, files = nil)
        return false unless File.exist?(path(package))
        return files.all? { |file| File.exist?(File.join(dir, file)) } if files

        walk(package.name) do |file|
          return false unless File.exist?(File.join(dir, file))

          File.binread(File.join(dir, file))
        end
        true
      end

      # Returns every file written (relative to www/community), for the lock.
      def install_with(package, release, previous = nil)
        FileUtils.mkdir_p(dir)
        written = walk(package.name) { |file| save(file, fetch(release, File.basename(file))) }
        (Array(previous) - written).each { |file| remove(file) }
        written
      end

      def install(package, release) = install_with(package, release)

      private

      def dir = target('www', 'community')

      # Visits the entry and the chunks it imports, transitively; the block returns a file's content.
      def walk(entry)
        pending = [entry]
        seen = []
        until pending.empty?
          file = pending.shift
          next if seen.include?(file)

          seen << file
          pending.concat(chunks(file, yield(file)))
        end
        seen
      end

      # Chunk paths relative to www/community; references that leave it are ignored.
      def chunks(from, data)
        data.b.scan(CHUNK_REF).flatten.uniq.filter_map { |spec| resolve(from, spec.dup.force_encoding(Encoding::UTF_8)) }
      end

      def resolve(from, spec)
        relative = if spec.start_with?(LOCAL_ROOT)
                     spec.delete_prefix(LOCAL_ROOT)
                   else
                     (Pathname(File.dirname(from)) + spec).cleanpath.to_s
                   end
        relative unless relative.start_with?('../', '/') || relative == '..'
      end

      def save(file, data)
        full = File.join(dir, file)
        FileUtils.mkdir_p(File.dirname(full))
        File.binwrite(full, data)
        data
      end

      def remove(file)
        full = File.join(dir, file)
        File.delete(full) if !file.start_with?('../', '/') && File.file?(full)
      end

      def fetch(release, filename)
        url = release.asset_url(filename)
        return github.download(url) if url

        @tarballs ||= {}
        (@tarballs[release.tarball_url] ||= tarball(release)).find_file(filename)
      end
    end
  end
end
