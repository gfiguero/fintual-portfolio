require "order"

class Portfolio
  def initialize(holdings:, target_allocation:)
    raise ArgumentError, "target allocation must sum to 1" unless target_allocation.values.sum == 1

    @holdings = holdings
    @target_allocation = target_allocation
  end

  def rebalance
    total = total_value
    orders = stocks.filter_map { |stock| order_for(stock, total) }
    orders.partition { |order| order.side == :sell }.flatten
  end

  private

  def stocks
    @holdings.keys | @target_allocation.keys
  end

  def order_for(stock, total)
    target_value = total * @target_allocation.fetch(stock, 0)
    delta = Rational(target_value - value_of(stock), stock.current_price)
    return if delta.zero?

    Order.new(stock: stock, side: delta.negative? ? :sell : :buy, quantity: delta.abs)
  end

  def value_of(stock)
    @holdings.fetch(stock, 0) * stock.current_price
  end

  def total_value
    @holdings.keys.sum { |stock| value_of(stock) }
  end
end
