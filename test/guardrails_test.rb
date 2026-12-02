require "minitest/autorun"
require "stock"
require "portfolio"

class GuardrailsTest < Minitest::Test
  def setup
    @meta = Stock.new("META", 100)
    @aapl = Stock.new("AAPL", 50)
    @holdings = { @meta => 6, @aapl => 8 }
    @target = { @meta => 2/5r, @aapl => 3/5r }
  end

  def test_blocks_allocation_changed_to_not_sum_one_after_construction
    portfolio = Portfolio.new(holdings: @holdings, target_allocation: @target)
    @target[@aapl] = 1/5r

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "la distribución objetivo debe sumar 1 y suma 3/5", error.message
  end

  def test_blocks_negative_quantity_at_construction
    error = assert_raises(Portfolio::GuardrailViolation) do
      Portfolio.new(holdings: { @meta => -3, @aapl => 8 }, target_allocation: @target)
    end
    assert_match "la cantidad de META no puede ser negativa: -3", error.message
  end

  def test_blocks_negative_quantity_set_after_construction
    portfolio = Portfolio.new(holdings: @holdings, target_allocation: @target)
    @holdings[@aapl] = -1

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "la cantidad de AAPL no puede ser negativa: -1", error.message
  end

  def test_blocks_zero_price
    portfolio = Portfolio.new(holdings: { Stock.new("META", 0) => 1 }, target_allocation: { @aapl => 1 })

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "el precio de META debe ser positivo: 0", error.message
  end

  def test_blocks_negative_price_of_target_stock_not_held
    portfolio = Portfolio.new(holdings: { @meta => 1 }, target_allocation: { Stock.new("NVDA", -5) => 1 })

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "el precio de NVDA debe ser positivo: -5", error.message
  end

  def test_blocks_same_symbol_with_different_prices
    portfolio = Portfolio.new(
      holdings: { Stock.new("META", 100) => 1 },
      target_allocation: { Stock.new("META", 120) => 1/2r, @aapl => 1/2r }
    )

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "META tiene precios distintos: 100 y 120", error.message
  end

  def test_blocks_selling_more_than_held
    portfolio = with_faulty_orders(sell(@meta, 7), buy(@aapl, 14))

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "se venderían 7 META pero solo hay 6", error.message
  end

  def test_blocks_unbalanced_sells_and_buys
    portfolio = with_faulty_orders(sell(@meta, 2), buy(@aapl, 5))

    error = assert_raises(Portfolio::GuardrailViolation) { portfolio.rebalance }
    assert_match "las ventas (200) y las compras (250) no cuadran", error.message
  end

  private

  def with_faulty_orders(*orders)
    faulty = Class.new(Portfolio) do
      define_method(:compute_orders) { orders }
      private :compute_orders
    end
    faulty.new(holdings: @holdings, target_allocation: @target)
  end

  def sell(stock, quantity) = Order.new(stock: stock, side: :sell, quantity: quantity)

  def buy(stock, quantity) = Order.new(stock: stock, side: :buy, quantity: quantity)
end
