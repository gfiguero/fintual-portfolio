require "minitest/autorun"
require "evaluation"

class RandomPortfoliosTest < Minitest::Test
  def test_same_seed_generates_same_portfolios
    assert_equal Evaluation.random_scenarios(count: 20, seed: 7),
                 Evaluation.random_scenarios(count: 20, seed: 7)
  end

  def test_random_portfolios_satisfy_all_invariants
    failures = Evaluation.random_scenarios(count: 500, seed: Evaluation::SEED).reject do |scenario|
      result = Evaluation.run(scenario)
      result.error.nil? && result.report.ok?
    end

    assert_empty failures.map { |scenario| scenario[:name] }
  end
end
