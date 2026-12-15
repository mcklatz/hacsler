# frozen_string_literal: true

require_relative 'lib/hacsler/version'

Gem::Specification.new do |spec|
  spec.name = 'hacsler'
  spec.version = Hacsler::VERSION
  spec.authors = ['mcklatz']
  spec.summary = 'Installs Home Assistant custom integrations, cards and themes from GitHub releases'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.2'

  spec.files = Dir['lib/**/*.rb', 'exe/*', 'packages.yml', 'README.md']
  spec.bindir = 'exe'
  spec.executables = ['hacsler']
  spec.require_paths = ['lib']
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.add_dependency 'faraday', '~> 2.9'
  spec.add_dependency 'faraday-follow_redirects', '~> 0.3'
  spec.add_dependency 'faraday-retry', '~> 2.2'
  spec.add_dependency 'minitar', '~> 1.0'
  spec.add_dependency 'octokit', '~> 10.0'
  spec.add_dependency 'pastel', '~> 0.8'
  spec.add_dependency 'rubyzip', '~> 3.0'
  spec.add_dependency 'thor', '~> 1.3'
  spec.add_dependency 'tty-command', '~> 0.10'
  spec.add_dependency 'tty-progressbar', '~> 0.18'
  spec.add_dependency 'tty-screen', '~> 0.8'
  spec.add_dependency 'tty-spinner', '~> 0.9'
  spec.add_dependency 'tty-table', '~> 0.12'
  spec.add_dependency 'tty-which', '~> 0.5'
  spec.add_dependency 'zeitwerk', '~> 2.6'
end
