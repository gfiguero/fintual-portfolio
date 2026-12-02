class Stock
  attr_reader :symbol

  def initialize(symbol, price)
    @symbol = symbol
    @price = price
  end

  def current_price
    @price
  end

  def ==(other)
    other.is_a?(Stock) && symbol == other.symbol
  end
  alias eql? ==

  def hash
    symbol.hash
  end
end
