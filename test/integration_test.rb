# frozen_string_literal: true

require_relative 'test_helper'

class IntegrationTest < Minitest::Test
  def setup = @dir = Dir.mktmpdir
  def teardown = FileUtils.rm_rf(@dir)

  def test_placeholder_version_gets_release_tag
    assert_equal '4.2.1', installed_version('{"domain": "foo", "version": "0.0.0"}', 'v4.2.1')
  end

  def test_missing_version_gets_release_tag
    assert_equal '1.18.2', installed_version('{"domain": "foo"}', '1.18.2')
  end

  def test_real_version_is_kept
    assert_equal '2.0.0', installed_version('{"domain": "foo", "version": "2.0.0"}', 'v9.9.9')
  end

  def test_non_version_tag_is_ignored
    assert_equal '0.0.0', installed_version('{"domain": "foo", "version": "0.0.0"}', 'HEAD')
  end

  private

  def installed_version(manifest, tag)
    github = SingleTarballGithub.new(TarballFactory.build('custom_components/foo/manifest.json' => manifest))
    release = Hacsler::Release.new(tag: tag, assets: {}, tarball_url: 'https://example.test/t')
    Hacsler::Installers::Integration.new(config_dir: @dir, github: github)
                                    .install(Fixtures::PACKAGES.first, release)
    JSON.parse(File.read(File.join(@dir, 'custom_components/foo/manifest.json')))['version']
  end

  # Serves one prepared tarball.
  SingleTarballGithub = Struct.new(:bytes) do
    def download(_url) = bytes
  end
end
