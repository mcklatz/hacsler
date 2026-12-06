# frozen_string_literal: true

require_relative 'test_helper'

class AuditTest < Minitest::Test
  CommandResult = Struct.new(:out, :err)

  # Fakes running tools: name => JSON output.
  class FakeCommand
    def initialize(outputs) = @outputs = outputs
    def run!(name, *) = CommandResult.new(@outputs.fetch(name), '')
  end

  # Fakes looking tools up in PATH.
  class FakeWhich
    def initialize(present) = @present = present
    def exist?(name) = @present.include?(name)
  end

  OUTPUTS = {
    'bandit' => { results: [{ issue_severity: 'HIGH' }, { issue_severity: 'LOW' }] },
    'pip-audit' => { dependencies: [{ name: 'requests', vulns: [{ id: 'X' }] }] },
    'trivy' => { Results: [{ Vulnerabilities: [{ Severity: 'CRITICAL' }] }, { Vulnerabilities: nil }] }
  }.transform_values(&:to_json)

  def test_parses_tool_outputs
    assert_equal({ 'high' => 1, 'low' => 1 }, tool(Hacsler::Audit::Bandit).call('dir').counts)
    assert_equal({ 'vulns' => 1 }, tool(Hacsler::Audit::PipAudit).call('req.txt').counts)
    assert_equal({ 'critical' => 1 }, tool(Hacsler::Audit::Trivy).call('img').counts)
  end

  def test_missing_tool_is_reported_not_raised
    result = tool(Hacsler::Audit::Trivy, present: []).call('img')

    assert_equal :absent, result.status
  end

  def test_sources_collect_pinned_requirements_and_images
    Dir.mktmpdir do |dir|
      sources = build_sources(dir)

      assert_equal ['requests==2.0.0'], sources.requirements
      assert_equal %w[eclipse-mosquitto:2 homeassistant/home-assistant:stable], sources.images.sort
    end
  end

  def test_command_returns_one_when_issues_found
    Dir.mktmpdir do |dir|
      tools = { bandit: tool(Hacsler::Audit::Bandit), pip_audit: tool(Hacsler::Audit::PipAudit),
                trivy: tool(Hacsler::Audit::Trivy) }

      assert_equal 1, Hacsler::Commands::Audit.new(sources: build_sources(dir), ui: FakeUi.new, tools: tools).call
    end
  end

  private

  def tool(klass, present: OUTPUTS.keys)
    klass.new(command: FakeCommand.new(OUTPUTS), which: FakeWhich.new(present))
  end

  def build_sources(dir)
    target = File.join(dir, 'custom_components')
    Hacsler::Tarball.new(TarballFactory.sample).extract_dir('custom_components', target)
    compose = File.join(dir, 'docker-compose.yml')
    File.write(compose, { 'services' => { 'ha' => { 'image' => 'homeassistant/home-assistant:stable' },
                                          'mqtt' => { 'image' => 'eclipse-mosquitto:2' } } }.to_yaml)
    Hacsler::Audit::Sources.new(config_dir: dir, compose_file: compose)
  end
end
