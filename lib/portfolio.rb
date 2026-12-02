class Portfolio
  def initialize(holdings:, target_allocation:)
    @holdings = holdings
    @target_allocation = target_allocation
  end

  def rebalance
    []
  end
end
