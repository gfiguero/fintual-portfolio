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
end
