require "order"

class Portfolio
  def initialize(holdings:, target_allocation:)
    @holdings = holdings
    @target_allocation = target_allocation
  end

  def rebalance
    total = total_value
    orders = @holdings.filter_map do |stock, quantity|
      target_value = total * @target_allocation[stock]
      delta = (target_value - quantity * stock.current_price) / stock.current_price
      next if delta.zero?

      Order.new(stock: stock, side: delta.negative? ? :sell : :buy, quantity: delta.abs)
    end
    orders.partition { |order| order.side == :sell }.flatten
  end

  private

  def total_value
    @holdings.sum { |stock, quantity| quantity * stock.current_price }
  end
end
