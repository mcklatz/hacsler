# frozen_string_literal: true

require_relative 'test_helper'

class SettingsTest < Minitest::Test
  def setup
    @root = Dir.mktmpdir
    @settings_path = File.join(@root, 'settings', 'config.yml')
  end

  def teardown
    FileUtils.remove_entry(@root)
  end

  def test_argument_wins_over_everything
    arg = ha_dir('arg')
    ha_dir('env')

    assert_equal arg, build(env: { 'HACSLER_CONFIG' => File.join(@root, 'env') }).config_dir(arg)
  end

  def test_env_wins_over_settings_file_and_cwd
    env_dir = ha_dir('env')
    write_settings('config_dir' => ha_dir('saved'))
    ha_dir('config')

    assert_equal env_dir, build(env: { 'HACSLER_CONFIG' => env_dir }).config_dir
  end

  def test_settings_file_wins_over_cwd
    saved = ha_dir('saved')
    write_settings('config_dir' => saved)
    ha_dir('config')

    assert_equal saved, build.config_dir
  end

  def test_falls_back_to_cwd_config
    assert_equal ha_dir('config'), build.config_dir
  end

  def test_skips_candidates_without_marker
    FileUtils.mkdir_p(File.join(@root, 'empty'))
    dir = ha_dir('config')

    assert_equal dir, build(env: { 'HACSLER_CONFIG' => File.join(@root, 'empty') }).config_dir
  end

  def test_raises_when_nothing_found
    error = assert_raises(Hacsler::Error) { build.config_dir }

    assert_match(/not found/, error.message)
  end

  def test_raises_for_argument_without_marker
    assert_raises(Hacsler::Error) { build.config_dir(File.join(@root, 'nope')) }
  end

  def test_default_path_honors_xdg_config_home
    assert_equal '/x/hacsler/config.yml', Hacsler::Settings.default_path('XDG_CONFIG_HOME' => '/x')
  end

  def test_packages_option_wins_over_settings_file
    write_settings('packages' => 'saved.yml')

    assert_equal File.join(@root, 'opt.yml'), build.packages('opt.yml')
  end

  def test_packages_from_settings_file
    write_settings('packages' => 'saved.yml')

    assert_equal File.join(@root, 'saved.yml'), build.packages
  end

  def test_packages_default_is_bundled_catalog
    assert_equal Hacsler::Catalog::DEFAULT_PATH, build.packages
  end

  def test_compose_option_wins
    config = ha_dir('ha/config')

    assert_equal File.join(@root, 'opt.yaml'),
                 build(env: { 'HACSLER_COMPOSE' => 'env.yaml' }).compose('opt.yaml', config)
  end

  def test_compose_env_wins_over_settings_and_autodetect
    config = ha_dir('ha/config')
    write_settings('compose' => 'saved.yaml')
    touch('ha/compose.yaml')

    assert_equal File.join(@root, 'env.yaml'), build(env: { 'HACSLER_COMPOSE' => 'env.yaml' }).compose(nil, config)
  end

  def test_compose_settings_wins_over_autodetect
    config = ha_dir('ha/config')
    write_settings('compose' => 'saved.yaml')
    touch('ha/compose.yaml')

    assert_equal File.join(@root, 'saved.yaml'), build.compose(nil, config)
  end

  def test_compose_autodetects_each_known_name
    Hacsler::Settings::COMPOSE_FILES.each do |name|
      config = ha_dir("ha-#{name}/config")
      touch("ha-#{name}/#{name}")

      assert_equal File.join(@root, "ha-#{name}", name), build.compose(nil, config)
    end
  end

  def test_compose_prefers_compose_yaml_over_docker_compose
    config = ha_dir('ha/config')
    touch('ha/docker-compose.yml')
    touch('ha/compose.yaml')

    assert_equal File.join(@root, 'ha', 'compose.yaml'), build.compose(nil, config)
  end

  def test_compose_defaults_to_docker_compose_yml_when_missing
    config = ha_dir('ha/config')

    assert_equal File.join(@root, 'ha', 'docker-compose.yml'), build.compose(nil, config)
  end

  def test_save_config_dir_roundtrip
    dir = ha_dir('config')
    build.save_config_dir(dir)

    assert_equal dir, build(env: {}, cwd: File.join(@root, 'elsewhere')).config_dir
  end

  def test_save_config_dir_keeps_other_keys
    write_settings('compose' => 'saved.yaml')
    build.save_config_dir(ha_dir('config'))

    assert_equal 'saved.yaml', YAML.safe_load_file(@settings_path)['compose']
  end

  def test_save_config_dir_requires_marker
    assert_raises(Hacsler::Error) { build.save_config_dir(File.join(@root, 'nope')) }
  end

  private

  def build(env: {}, cwd: @root)
    Hacsler::Settings.new(env: env, path: @settings_path, cwd: cwd)
  end

  def ha_dir(name)
    dir = File.join(@root, name)
    FileUtils.mkdir_p(dir)
    File.write(File.join(dir, 'configuration.yaml'), '')
    dir
  end

  def touch(name)
    path = File.join(@root, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, '')
  end

  def write_settings(data)
    FileUtils.mkdir_p(File.dirname(@settings_path))
    File.write(@settings_path, YAML.dump(data))
  end
end
