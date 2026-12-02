require "minitest/autorun"
require "stock"
require "portfolio"

class PortfolioTest < Minitest::Test
  def setup
    @meta = Stock.new("META", 100)
    @aapl = Stock.new("AAPL", 50)
  end

  def test_balanced_portfolio_needs_no_orders
    portfolio = Portfolio.new(
      holdings: { @meta => 4, @aapl => 12 },
      target_allocation: { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    assert_empty portfolio.rebalance
  end

  def test_sells_overweight_and_buys_underweight
    portfolio = Portfolio.new(
      holdings: { @meta => 6, @aapl => 8 },
      target_allocation: { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    assert_equal [
      Order.new(stock: @meta, side: :sell, quantity: 2),
      Order.new(stock: @aapl, side: :buy, quantity: 4)
    ], portfolio.rebalance
  end

  def test_buys_target_stock_not_held
    portfolio = Portfolio.new(
      holdings: { @meta => 10 },
      target_allocation: { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    assert_equal [
      Order.new(stock: @meta, side: :sell, quantity: 6),
      Order.new(stock: @aapl, side: :buy, quantity: 12)
    ], portfolio.rebalance
  end

  def test_sells_entire_position_outside_target
    tsla = Stock.new("TSLA", 200)
    portfolio = Portfolio.new(
      holdings: { @meta => 4, @aapl => 12, tsla => 5 },
      target_allocation: { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    assert_equal [
      Order.new(stock: tsla, side: :sell, quantity: 5),
      Order.new(stock: @meta, side: :buy, quantity: 4),
      Order.new(stock: @aapl, side: :buy, quantity: 12)
    ], portfolio.rebalance
  end

  def test_computes_exact_fractional_quantities
    portfolio = Portfolio.new(
      holdings: { @meta => 1, @aapl => 1 },
      target_allocation: { @meta => 1 }
    )

    assert_equal [
      Order.new(stock: @aapl, side: :sell, quantity: 1),
      Order.new(stock: @meta, side: :buy, quantity: Rational(1, 2))
    ], portfolio.rebalance
  end
end
