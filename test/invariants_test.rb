require "minitest/autorun"
require "stock"
require "invariants"

class InvariantsTest < Minitest::Test
  def setup
    @meta = Stock.new("META", 100)
    @aapl = Stock.new("AAPL", 50)
    @holdings = { @meta => 6, @aapl => 8 }
    @target = { @meta => 2/5r, @aapl => 3/5r }
  end

  def test_correct_rebalance_satisfies_all_invariants
    report = check(sell(@meta, 2), buy(@aapl, 4))

    assert report.ok?, report.results.inspect
    assert_equal 0, report.max_weight_error
  end

  def test_detects_value_not_preserved
    refute check(sell(@meta, 2), buy(@aapl, 5)).results[:value_preserved]
  end

  def test_detects_weights_off_target
    report = check(sell(@meta, 1), buy(@aapl, 2))

    refute report.results[:weights_match]
    assert_equal 1/10r, report.max_weight_error
  end

  def test_detects_selling_more_than_held
    refute check(sell(@meta, 7), buy(@aapl, 14)).results[:no_oversell]
  end

  def test_detects_money_appearing_or_disappearing
    refute check(sell(@meta, 2), buy(@aapl, 5)).results[:self_financed]
  end

  def test_detects_non_idempotent_rebalance
    refute check(sell(@meta, 1), buy(@aapl, 2)).results[:idempotent]
  end

  private

  def check(*orders)
    Invariants.check(@holdings, @target, orders)
  end

  def sell(stock, quantity) = Order.new(stock: stock, side: :sell, quantity: quantity)

  def buy(stock, quantity) = Order.new(stock: stock, side: :buy, quantity: quantity)
end
