# frozen_string_literal: true

require_relative 'test_helper'

class VersionCheckTest < Minitest::Test
  def test_statuses
    {
      [nil, 'v1.0.0'] => :missing,
      ['v1.0.0', 'v1.0.0'] => :current,
      ['v1.2.0', 'v1.10.0'] => :outdated,
      ['2.0', 'v1.9'] => :ahead,
      ['HEAD', 'v1.0.0'] => :changed
    }.each do |(installed, latest), expected|
      assert_equal expected, Hacsler::VersionCheck.status(installed, latest), "#{installed} vs #{latest}"
    end
  end
end
