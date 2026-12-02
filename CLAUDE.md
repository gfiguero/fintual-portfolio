# Fintual Portfolio — referencia del proyecto

Ejercicio de postulación a Fintual: una clase `Portfolio` con una colección de
`Stock`s, cada uno con `current_price`, y una distribución objetivo. El método
`rebalance` indica qué vender y qué comprar para volver a esa distribución.

## Convenciones

- Ruby + Minitest, desarrollado con TDD estricto: rojo → verde → refactor.
- Un commit por ciclo TDD, para que el historial muestre el razonamiento.
- **Sin comentarios en el código.** Toda explicación vive en este archivo.
- Correr los tests: `ruby -Ilib -Itest test/portfolio_test.rb`

## API

```ruby
meta = Stock.new("META", 100)
aapl = Stock.new("AAPL", 50)

portfolio = Portfolio.new(
  holdings:          { meta => 6, aapl => 8 },
  target_allocation: { meta => Rational(2, 5), aapl => Rational(3, 5) }
)

portfolio.rebalance
```

`rebalance` devuelve una lista de `Order(stock:, side:, quantity:)` con
`side` en `:buy` o `:sell` y `quantity` siempre positiva.

## Decisiones de diseño

### 1. Se permiten fracciones de acción

La cantidad a operar es exacta:
`(valor_total × peso_objetivo − valor_actual) / precio`.
Todo el cálculo usa `Rational` para evitar errores de punto flotante
(`0.1 + 0.2 != 0.3`) y poder afirmar igualdades exactas en los tests.
Comprar solo acciones enteras convertiría el problema en uno de redondeo y
optimización; queda fuera de alcance.

### 2. La distribución objetivo debe sumar exactamente 1

Si no suma 1, o si algún peso es negativo, `Portfolio.new` lanza
`ArgumentError`. Se prefiere fallar temprano a normalizar en silencio
(40/40 → 50/50 escondería un error de tipeo) o a inventar un concepto de
efectivo. Los pesos deben ser `Rational` (o enteros) porque la suma se compara
exactamente, sin tolerancia.

### 3. Acciones fuera de la distribución y acciones no poseídas

- Una acción que está en el portfolio pero no en el objetivo tiene objetivo
  implícito de 0% y se vende entera.
- Una acción que está en el objetivo pero no en el portfolio se trata como
  cantidad 0 y se compra.
- La distribución objetivo usa objetos `Stock` como clave (no símbolos), para
  conocer el precio de una acción que todavía no se posee.

### Supuestos menores

- `rebalance` es puro: calcula órdenes y no modifica el portfolio.
- Se rebalancea sobre el valor total actual, sin aportes ni retiros; lo vendido
  financia exactamente lo comprado.
- Sin comisiones ni monto mínimo; no se emiten órdenes de cantidad 0.
- Las ventas se listan antes que las compras, porque en la práctica las ventas
  liberan la caja que financia las compras.
- `Stock#current_price` recibe el precio al construirse para que los tests sean
  deterministas; en producción consultaría una fuente de precios.
