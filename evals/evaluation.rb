require "stock"
require "portfolio"
require "invariants"

module Evaluation
  Result = Data.define(:name, :orders, :report, :error)

  module_function

  def run(scenario)
    holdings, target = build(scenario)
    orders = Portfolio.new(holdings: holdings, target_allocation: target).rebalance
    Result.new(name: scenario[:name], orders: orders, report: Invariants.check(holdings, target, orders), error: nil)
  rescue ArgumentError => e
    Result.new(name: scenario[:name], orders: [], report: nil, error: e)
  end

  def build(scenario)
    stocks = scenario[:prices].to_h { |symbol, price| [symbol, Stock.new(symbol, price)] }
    [scenario[:holdings].transform_keys(stocks), scenario[:target].transform_keys(stocks)]
  end

  def matches_expected?(scenario, result)
    expected = scenario[:expected]
    return result.error.is_a?(expected) if expected.is_a?(Class)

    result.error.nil? && summary(result.orders) == expected
  end

  def summary(orders)
    orders.map { |order| [order.side, order.stock.symbol, order.quantity] }
  end
end
