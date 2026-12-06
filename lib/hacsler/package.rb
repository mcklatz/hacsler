# frozen_string_literal: true

module Hacsler
  Package = Data.define(:kind, :repo, :name) do
    def to_s = "#{name} (#{repo})"
  end
end
