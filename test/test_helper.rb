# frozen_string_literal: true

require 'fileutils'
require 'json'
require 'minitest/autorun'
require 'minitar'
require 'stringio'
require 'tmpdir'
require 'yaml'
require 'zlib'
require_relative '../lib/hacsler'

# Builds a .tar.gz in memory: { 'path/in/repo' => 'content' }.
module TarballFactory
  ROOT = 'owner-repo-abc123'

  def self.build(files)
    io = StringIO.new(+'', 'wb')
    gzip = Zlib::GzipWriter.new(io)
    Minitar::Writer.open(gzip) do |tar|
      files.each do |path, data|
        tar.add_file_simple("#{ROOT}/#{path}", mode: 0o644, size: data.bytesize) { |file| file.write(data) }
      end
    end
    gzip.close
    io.string
  end

  def self.sample
    build('custom_components/foo/manifest.json' => '{"requirements": ["requests==2.0.0", "loose>=1"]}',
          'dist/card.js' => 'js', 'themes/dark.yaml' => 'dark: {}')
  end
end

# Fakes GitHub: tags are set per repo, one shared tarball for all.
class FakeGithub
  attr_reader :downloads

  def initialize(tags: {}, broken: [])
    @tags = tags
    @broken = broken
    @downloads = 0
  end

  def latest_release(repo)
    raise Hacsler::Error, 'API unavailable' if @broken.include?(repo)

    Hacsler::Release.new(tag: @tags.fetch(repo, 'v1.0.0'), assets: {}, tarball_url: 'https://example.test/t')
  end

  def download(_url)
    @downloads += 1
    TarballFactory.sample
  end
end

# Terminal-free Ui: records rendered tables.
class FakeUi
  NullBar = Struct.new(:n) { def advance(*) = nil }

  attr_reader :tables, :steps, :infos

  def initialize
    @tables = []
    @steps = []
    @infos = []
  end

  def title(*) = nil
  def success(*) = nil
  def failure(*) = nil
  def info(text) = infos << text
  def badge(status, text = status.to_s) = text
  def progress(_total) = NullBar.new

  # Records every label passed to the step callback.
  def spinner(text)
    steps << text
    yield ->(label) { steps << label }
  end

  def table(header, rows) = tables << [header, rows]
  def last_rows = tables.last.last
end

module Fixtures
  PACKAGES = [
    Hacsler::Package.new(:integration, 'a/foo', 'foo'),
    Hacsler::Package.new(:card, 'a/card', 'card.js'),
    Hacsler::Package.new(:theme, 'a/themes', 'themes')
  ].freeze
end
