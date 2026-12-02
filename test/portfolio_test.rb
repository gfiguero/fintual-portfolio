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

  def test_applying_orders_reaches_target_and_is_self_financed
    tsla = Stock.new("TSLA", 237)
    nvda = Stock.new("NVDA", 131)
    holdings = { @meta => 7, @aapl => 3, tsla => 11 }
    target = { @meta => Rational(1, 3), @aapl => Rational(1, 6), nvda => Rational(1, 2) }
    orders = Portfolio.new(holdings: holdings, target_allocation: target).rebalance

    after = apply(orders, holdings)
    total = after.sum { |stock, quantity| quantity * stock.current_price }
    sold, bought = orders.partition { |order| order.side == :sell }.map do |side|
      side.sum { |order| order.quantity * order.stock.current_price }
    end

    after.each do |stock, quantity|
      assert_equal target.fetch(stock, 0), quantity * stock.current_price / total
    end
    assert_equal sold, bought
  end

  def test_treats_distinct_instances_with_same_symbol_as_same_stock
    portfolio = Portfolio.new(
      holdings: { Stock.new("META", 100) => 6, @aapl => 8 },
      target_allocation: { Stock.new("META", 100) => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    assert_equal [
      Order.new(stock: @meta, side: :sell, quantity: 2),
      Order.new(stock: @aapl, side: :buy, quantity: 4)
    ], portfolio.rebalance
  end

  def test_ignores_changes_to_given_hashes_after_construction
    holdings = { @meta => 6, @aapl => 8 }
    target = { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    portfolio = Portfolio.new(holdings: holdings, target_allocation: target)

    holdings[@meta] = 100
    target[@meta] = Rational(3, 5)
    target[@aapl] = Rational(2, 5)

    assert_equal [
      Order.new(stock: @meta, side: :sell, quantity: 2),
      Order.new(stock: @aapl, side: :buy, quantity: 4)
    ], portfolio.rebalance
  end

  def test_rejects_target_allocation_not_summing_one
    assert_raises(Portfolio::GuardrailViolation) do
      Portfolio.new(
        holdings: { @meta => 1 },
        target_allocation: { @meta => Rational(2, 5), @aapl => Rational(2, 5) }
      )
    end
  end

  def test_rejects_negative_target_weights
    assert_raises(Portfolio::GuardrailViolation) do
      Portfolio.new(
        holdings: { @meta => 1 },
        target_allocation: { @meta => Rational(3, 2), @aapl => Rational(-1, 2) }
      )
    end
  end

  def test_rebalance_does_not_mutate_portfolio
    holdings = { @meta => 6, @aapl => 8 }
    portfolio = Portfolio.new(
      holdings: holdings,
      target_allocation: { @meta => Rational(2, 5), @aapl => Rational(3, 5) }
    )

    first = portfolio.rebalance

    assert_equal({ @meta => 6, @aapl => 8 }, holdings)
    assert_equal first, portfolio.rebalance
  end

  private

  def apply(orders, holdings)
    orders.each_with_object(holdings.dup) do |order, result|
      signed = order.side == :sell ? -order.quantity : order.quantity
      result[order.stock] = result.fetch(order.stock, 0) + signed
    end
  end
end
