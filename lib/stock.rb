class Stock
  attr_reader :symbol

  def initialize(symbol, price)
    @symbol = symbol
    @price = price
  end

  def current_price
    @price
  end
end
