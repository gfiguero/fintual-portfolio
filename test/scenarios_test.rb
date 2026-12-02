require "minitest/autorun"
require "evaluation"
require "scenarios"

class ScenariosTest < Minitest::Test
  SCENARIOS.each do |scenario|
    define_method("test_#{scenario[:name]}") do
      result = Evaluation.run(scenario)

      assert Evaluation.matches_expected?(scenario, result),
             "esperado #{scenario[:expected].inspect}, obtenido #{result.error || Evaluation.summary(result.orders).inspect}"
      assert result.report.ok?, result.report.results.inspect if result.report
    end
  end
end
