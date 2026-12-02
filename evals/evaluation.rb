require "stock"
require "portfolio"
require "invariants"

module Evaluation
  Result = Data.define(:name, :orders, :report, :error)
  SEED = 42
  SYMBOLS = %w[META AAPL TSLA NVDA AMZN GOOG MSFT NFLX].freeze

  module_function

  def random_scenarios(count:, seed:)
    rng = Random.new(seed)
    Array.new(count) { |index| random_scenario(rng, index) }
  end

  def random_scenario(rng, index)
    symbols = SYMBOLS.sample(rng.rand(1..SYMBOLS.size), random: rng)
    held = symbols.select { rng.rand < 0.7 }
    targeted = symbols.select { rng.rand < 0.7 }.then { |list| list.empty? ? [symbols.first] : list }
    raw_weights = targeted.to_h { |symbol| [symbol, rng.rand(1..10)] }

    {
      name: "aleatorio ##{index}",
      prices: symbols.to_h { |symbol| [symbol, Rational(rng.rand(1..100_000), 100)] },
      holdings: held.to_h { |symbol| [symbol, Rational(rng.rand(0..100_000), rng.rand(1..100))] },
      target: raw_weights.transform_values { |weight| Rational(weight, raw_weights.values.sum) }
    }
  end

  def run(scenario)
    holdings, target = build(scenario)
    orders = Portfolio.new(holdings: holdings, target_allocation: target).rebalance
    Result.new(name: scenario[:name], orders: orders, report: Invariants.check(holdings, target, orders), error: nil)
  rescue Portfolio::GuardrailViolation => e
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
