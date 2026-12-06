# frozen_string_literal: true

require_relative 'test_helper'

class TarballTest < Minitest::Test
  def setup
    @tarball = Hacsler::Tarball.new(
      TarballFactory.build(
        'custom_components/foo/manifest.json' => '{}',
        'custom_components/foo/translations/ru.json' => 'ru',
        'dist/card.js' => 'dist',
        'src/nested/card.js' => 'nested'
      )
    )
  end

  def test_extract_dir_copies_tree_without_prefix
    Dir.mktmpdir do |dir|
      @tarball.extract_dir('custom_components/foo', dir)

      assert_equal 'ru', File.read(File.join(dir, 'translations/ru.json'))
    end
  end

  def test_extract_dir_raises_when_missing
    assert_raises(Hacsler::Error) { @tarball.extract_dir('custom_components/bar', '/tmp/unused') }
  end

  def test_find_file_prefers_shallowest_path
    assert_equal 'dist', @tarball.find_file('card.js')
  end
end
