# frozen_string_literal: true

require_relative 'test_helper'

class CardTest < Minitest::Test
  ASSETS = {
    'sankey.js' => 'export{J as default}from"./sankey-core-1a2b3c.js";',
    'sankey-core-1a2b3c.js' => 'const a=1;import("./sankey-editor-3c4d5e.js")',
    'sankey-editor-3c4d5e.js' => 'import{x}from"./sankey-core-1a2b3c.js";'
  }.freeze
  FILES = %w[sankey.js sankey-core-1a2b3c.js sankey-editor-3c4d5e.js].freeze

  # Serves release assets by URL "asset:<name>".
  class AssetGithub
    attr_reader :urls

    def initialize(files) = (@files = files) && (@urls = [])

    def download(url)
      @urls << url
      @files.fetch(url.delete_prefix('asset:'))
    end
  end

  def setup = @dir = Dir.mktmpdir
  def teardown = FileUtils.rm_rf(@dir)

  def test_fetches_every_chunk_once_and_returns_files_for_the_lock
    github = AssetGithub.new(ASSETS)

    assert_equal FILES, install('sankey.js', github, ASSETS)
    assert_equal FILES.sort, Dir.children(community).sort
    assert_equal 3, github.urls.size
  end

  def test_removes_only_chunks_the_lock_listed
    { 'sankey-core-9f8e7d6c.js' => 'old', 'sankey-bar.js' => 'another card', 'sankey-core-0000aa.js' => 'unknown' }
      .each { |name, data| write(name, data) }
    install('sankey.js', AssetGithub.new(ASSETS), ASSETS, previous: %w[sankey.js sankey-core-9f8e7d6c.js])

    assert_equal (FILES + %w[sankey-bar.js sankey-core-0000aa.js]).sort, Dir.children(community).sort
  end

  def test_resolves_parent_and_local_paths_and_ignores_escapes
    assets = { 'card.js' => 'import"./lib/a.js";import("/local/community/b.js")',
               'a.js' => 'export*from"../c.js";import"../../../secrets.js"', 'b.js' => '', 'c.js' => '' }

    assert_equal %w[card.js lib/a.js b.js c.js], install('card.js', AssetGithub.new(assets), assets)
  end

  def test_single_file_card_unchanged
    assets = { 'card.js' => 'customElements.define("x", X)' }

    assert_equal %w[card.js], install('card.js', AssetGithub.new(assets), assets)
    assert_equal %w[card.js], Dir.children(community)
  end

  private

  def community = File.join(@dir, 'www', 'community')

  def write(name, data)
    FileUtils.mkdir_p(community)
    File.write(File.join(community, name), data)
  end

  def install(name, github, assets, previous: nil)
    release = Hacsler::Release.new(tag: 'v1', assets: assets.keys.to_h { |n| [n, "asset:#{n}"] }, tarball_url: 'unused')
    Hacsler::Installers::Card.new(config_dir: @dir, github: github)
                             .install_with(Hacsler::Package.new(:card, 'a/sankey', name), release, previous)
  end
end

class CardInstalledTest < Minitest::Test
  def setup
    @dir = Dir.mktmpdir
    @community = File.join(@dir, 'www', 'community')
    FileUtils.mkdir_p(@community)
    File.write(File.join(@community, 'sankey.js'), CardTest::ASSETS['sankey.js'])
  end

  def teardown = FileUtils.rm_rf(@dir)

  def test_lock_without_files_reads_the_entry_once
    refute installer.installed?(package)
    CardTest::ASSETS.each { |name, data| File.write(File.join(@community, name), data) }

    assert installer.installed?(package)
  end

  def test_lock_files_are_only_checked_for_existence
    File.write(File.join(@community, 'sankey.js'), 'no imports here')

    refute installer.installed?(package, CardTest::FILES)
    assert installer.installed?(package, %w[sankey.js])
  end

  private

  def installer = Hacsler::Installers::Card.new(config_dir: @dir, github: nil)
  def package = Hacsler::Package.new(:card, 'a/sankey', 'sankey.js')
end

class CardLockTest < Minitest::Test
  def setup = @dir = Dir.mktmpdir
  def teardown = FileUtils.rm_rf(@dir)

  def test_lock_keeps_card_files_and_omits_them_for_other_packages
    lock = Hacsler::Lockfile.new(@dir)
    card = Hacsler::Package.new(:card, 'a/sankey', 'sankey.js')
    theme = Hacsler::Package.new(:theme, 'a/themes', 'themes')
    lock.record(card, 'v1', CardTest::FILES)
    lock.record(theme, 'v1')
    lock.save
    lock = Hacsler::Lockfile.new(@dir)

    assert_equal CardTest::FILES, lock.files(card)
    assert_nil lock.files(theme)
  end
end
