# frozen_string_literal: true

require_relative 'test_helper'

class ZipArchiveTest < Minitest::Test
  def test_extract_whole_archive
    zip = Hacsler::ZipArchive.new(ZipFactory.build('manifest.json' => '{}', 'www/app.js' => 'js'))
    Dir.mktmpdir do |dir|
      zip.extract_dir('', dir)

      assert_equal 'js', File.read(File.join(dir, 'www/app.js'))
    end
  end

  def test_unsafe_paths_are_skipped
    zip = Hacsler::ZipArchive.new(ZipFactory.build('../evil.sh' => 'x', 'ok.txt' => 'ok'))

    refute_includes zip, '../evil.sh'
    assert_includes zip, 'ok.txt'
  end
end
