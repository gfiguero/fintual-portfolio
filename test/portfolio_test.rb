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
end
