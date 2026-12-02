require "portfolio"

SCENARIOS = [
  {
    name: "ya balanceado",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 4, "AAPL" => 12 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: []
  },
  {
    name: "desbalanceado simple",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 6, "AAPL" => 8 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: [[:sell, "META", 2], [:buy, "AAPL", 4]]
  },
  {
    name: "META subió 4x",
    prices: { "META" => 400, "AAPL" => 50 },
    holdings: { "META" => 4, "AAPL" => 12 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: [[:sell, "META", 9/5r], [:buy, "AAPL", 72/5r]]
  },
  {
    name: "acción fuera del objetivo",
    prices: { "META" => 100, "AAPL" => 50, "TSLA" => 200 },
    holdings: { "META" => 4, "AAPL" => 12, "TSLA" => 5 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: [[:sell, "TSLA", 5], [:buy, "META", 4], [:buy, "AAPL", 12]]
  },
  {
    name: "peso objetivo cero explícito",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 3, "AAPL" => 2 },
    target: { "META" => 0, "AAPL" => 1 },
    expected: [[:sell, "META", 3], [:buy, "AAPL", 6]]
  },
  {
    name: "acción del objetivo no poseída",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 10 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: [[:sell, "META", 6], [:buy, "AAPL", 12]]
  },
  {
    name: "portafolio vacío",
    prices: { "META" => 100 },
    holdings: {},
    target: { "META" => 1 },
    expected: []
  },
  {
    name: "portafolio con valor cero",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 0, "AAPL" => 0 },
    target: { "META" => 2/5r, "AAPL" => 3/5r },
    expected: []
  },
  {
    name: "precios con decimales",
    prices: { "META" => 123.45r, "AAPL" => 67.89r },
    holdings: { "META" => 1, "AAPL" => 3 },
    target: { "META" => 1/2r, "AAPL" => 1/2r },
    expected: [[:sell, "AAPL", 1337/2263r], [:buy, "META", 1337/4115r]]
  },
  {
    name: "distribución no suma 100%",
    prices: { "META" => 100, "AAPL" => 50 },
    holdings: { "META" => 4, "AAPL" => 12 },
    target: { "META" => 2/5r, "AAPL" => 2/5r },
    expected: Portfolio::GuardrailViolation
  }
].freeze
