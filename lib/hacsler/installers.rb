# frozen_string_literal: true

module Hacsler
  module Installers
    def self.for(kind)
      { integration: Integration, card: Card, theme: Theme }.fetch(kind)
    end
  end
end
