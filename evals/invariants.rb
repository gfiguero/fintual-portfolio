require "portfolio"

module Invariants
  TOLERANCE = 0

  Report = Data.define(:results, :max_weight_error) do
    def ok? = results.values.all?
  end

  module_function

  def check(holdings, target_allocation, orders)
    after = apply(orders, holdings)
    max_weight_error = weight_errors(after, target_allocation).max || 0

    Report.new(
      results: {
        value_preserved: within_tolerance?(value(after) - value(holdings)),
        weights_match: within_tolerance?(max_weight_error),
        no_oversell: orders.none? { |o| o.side == :sell && o.quantity > holdings.fetch(o.stock, 0) },
        self_financed: within_tolerance?(traded(orders, :sell) - traded(orders, :buy)),
        idempotent: idempotent?(after, target_allocation)
      },
      max_weight_error: max_weight_error
    )
  end

  def idempotent?(holdings, target_allocation)
    Portfolio.new(holdings: holdings, target_allocation: target_allocation).rebalance.empty?
  rescue Portfolio::GuardrailViolation
    false
  end

  def apply(orders, holdings)
    orders.each_with_object(holdings.dup) do |order, result|
      signed = order.side == :sell ? -order.quantity : order.quantity
      result[order.stock] = result.fetch(order.stock, 0) + signed
    end
  end

  def weight_errors(holdings, target_allocation)
    total = value(holdings)
    return [] if total.zero?

    (holdings.keys | target_allocation.keys).map do |stock|
      weight = Rational(holdings.fetch(stock, 0) * stock.current_price, total)
      (weight - target_allocation.fetch(stock, 0)).abs
    end
  end

  def value(holdings)
    holdings.sum { |stock, quantity| quantity * stock.current_price }
  end

  def traded(orders, side)
    orders.select { |o| o.side == side }.sum { |o| o.quantity * o.stock.current_price }
  end

  def within_tolerance?(difference)
    difference.abs <= TOLERANCE
  end
end
