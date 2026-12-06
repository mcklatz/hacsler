# frozen_string_literal: true

require 'yaml'

module Hacsler
  class Catalog
    DEFAULT_PATH = File.expand_path('../../packages.yml', __dir__)

    def initialize(path = DEFAULT_PATH)
      @data = YAML.safe_load_file(path)
    end

    def packages
      integrations + cards + themes
    end

    private

    def integrations
      @data.fetch('integrations', {}).map { |repo, domain| Package.new(:integration, repo, domain) }
    end

    def cards
      @data.fetch('cards', {}).map { |repo, file| Package.new(:card, repo, file) }
    end

    def themes
      @data.fetch('themes', []).map { |repo| Package.new(:theme, repo, repo.split('/').last) }
    end
  end
end
