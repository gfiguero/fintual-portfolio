require "order"

class Portfolio
  class GuardrailViolation < StandardError; end

  def initialize(holdings:, target_allocation:)
    @holdings = holdings.dup.freeze
    @target_allocation = target_allocation.dup.freeze
    guard_allocation!
    guard_quantities!
  end

  def rebalance
    guard_allocation!
    guard_quantities!
    guard_prices!
    guard_consistent_prices!
    orders = compute_orders
    guard_no_oversell!(orders)
    guard_balanced!(orders)
    orders
  end

  private

  def compute_orders
    total = total_value
    orders = stocks.filter_map { |stock| order_for(stock, total) }
    orders.partition { |order| order.side == :sell }.flatten
  end

  def guard_allocation!
    @target_allocation.each do |stock, weight|
      violation!("el peso objetivo de #{stock.symbol} no puede ser negativo: #{weight}") if weight.negative?
    end
    sum = @target_allocation.values.sum
    violation!("la distribución objetivo debe sumar 1 y suma #{sum}") unless sum == 1
  end

  def guard_quantities!
    @holdings.each do |stock, quantity|
      violation!("la cantidad de #{stock.symbol} no puede ser negativa: #{quantity}") if quantity.negative?
    end
  end

  def guard_prices!
    stocks.each do |stock|
      price = stock.current_price
      violation!("el precio de #{stock.symbol} debe ser positivo: #{price}") unless price.positive?
    end
  end

  def guard_consistent_prices!
    @target_allocation.each_key do |stock|
      held, = @holdings.assoc(stock)
      next if held.nil? || held.current_price == stock.current_price

      violation!("#{stock.symbol} tiene precios distintos: #{held.current_price} y #{stock.current_price}")
    end
  end

  def guard_no_oversell!(orders)
    orders.select { |order| order.side == :sell }.each do |order|
      held = @holdings.fetch(order.stock, 0)
      next if order.quantity <= held

      violation!("se venderían #{order.quantity} #{order.stock.symbol} pero solo hay #{held}")
    end
  end

  def guard_balanced!(orders)
    sold = traded_value(orders, :sell)
    bought = traded_value(orders, :buy)
    violation!("las ventas (#{sold}) y las compras (#{bought}) no cuadran") unless sold == bought
  end

  def violation!(message)
    raise GuardrailViolation, message
  end

  def traded_value(orders, side)
    orders.select { |order| order.side == side }.sum { |order| order.quantity * order.stock.current_price }
  end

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
