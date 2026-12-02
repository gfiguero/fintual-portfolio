require "minitest/autorun"
require "stock"

class StockTest < Minitest::Test
  def test_stocks_with_same_symbol_are_equal_hash_keys
    a = Stock.new("META", 100)
    b = Stock.new("META", 100)

    assert_equal a, b
    assert a.eql?(b)
    assert_equal a.hash, b.hash
    assert_equal 1, { a => 1 }.merge(b => 2).size
  end

  def test_stocks_with_different_symbols_are_different
    refute_equal Stock.new("META", 100), Stock.new("AAPL", 100)
  end
end
