# Fintual Portfolio — referencia del proyecto

Ejercicio de postulación a Fintual: una clase `Portfolio` con una colección de
`Stock`s, cada uno con `current_price`, y una distribución objetivo. El método
`rebalance` indica qué vender y qué comprar para volver a esa distribución.

## Convenciones

- Ruby + Minitest, desarrollado con TDD estricto: rojo → verde → refactor.
- Un commit por ciclo TDD, para que el historial muestre el razonamiento.
- **Sin comentarios en el código.** Toda explicación vive en este archivo.
- Correr los tests: `rake`. Reporte de evals: `bin/verify` (el shebang es la
  única línea con `#`, necesaria para ejecutarlo).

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

## Bitácora TDD

Cada ciclo es un commit (`git log --reverse`).

1. Portfolio balanceado → sin órdenes. Implementación falsa (`[]`).
2. Desbalanceado → vende y compra. Aparece el cálculo real y `Order`.
3. Acción objetivo no poseída → se compra. Se recorre la unión de acciones.
4. Acción fuera del objetivo → se vende entera. Peso implícito 0.
5. Fracciones exactas. **Encontró un bug real**: con pesos enteros
   (`{ meta => 1 }`) Ruby hacía división entera y truncaba 1/2 acción a 0.
   Se corrigió usando `Rational(numerador, precio)`.
6. Propiedad: aplicar las órdenes deja la distribución exacta y lo vendido
   financia lo comprado. Pasó sin cambios; se validó con una mutación.
7. Distribución que no suma 1 → `ArgumentError`.
8. Peso negativo → `ArgumentError`.
9. `rebalance` no muta. Pasó sin cambios; se validó con una mutación.

10. Verificador de invariantes (`evals/invariants.rb`). Cada invariante tiene
    un test con órdenes incorrectas que demuestra que la detecta.
11. Diez escenarios como datos (`evals/scenarios.rb`). Todos pasaron sin
    cambios en `Portfolio`.
12. 500 portafolios aleatorios con semilla 42. Todos pasaron.

Los tests que pasan sin cambios en el código (6 y 9) verifican invariantes del
comportamiento ya construido; para no confiar en un test que nunca falló, se
introdujo temporalmente un error en el código y se confirmó que el test lo
detecta.

## Límites conocidos

Decisiones ya tomadas que dejan casos fuera de alcance a propósito.

- **Precios `Float` (decidido: límite documentado).** El cálculo solo es exacto
  con precios `Rational` o enteros. Con `Float` aparecen órdenes espurias: META
  a 0.1 y AAPL a 0.2, 3 META y 1 AAPL con objetivo 60/40 (ya balanceado) genera
  una venta de 5.55e-16 META y fallan cuatro invariantes. Se descartaron, por
  ahora, convertir con `current_price.to_r` y redondear cantidades con una
  tolerancia mayor que 0; ambas cambian el diseño. Los escenarios y los
  portafolios aleatorios usan solo precios `Rational`.
- **Solo fracciones de acción** (decisión 1). Operar con acciones enteras
  requeriría una estrategia de redondeo y una tolerancia en las invariantes.

## Pendiente por decidir

Casos que hoy no se validan ni se manejan. Cada uno sería un ciclo TDD más.

1. **Precio 0 o negativo.** Hoy un precio 0 lanza `ZeroDivisionError` y uno
   negativo produce órdenes sin sentido. Opciones: `ArgumentError` al
   construir el `Stock` o el `Portfolio`, o dejarlo.
2. **Cantidades negativas en `holdings`** (posiciones cortas). Hoy se aceptan y
   se rebalancean como si fueran válidas. Opciones: `ArgumentError`, o
   soportar posiciones cortas explícitamente.
3. **Pesos `Float` en la distribución.** Hoy se exige suma exacta a 1, por lo
   que `[0.01, 0.29, 0.7]` se rechaza. Opciones: mantener el rechazo, aceptar
   una tolerancia (p. ej. `1e-9`), o convertir con `rationalize`.
4. **Identidad de `Stock`.** Las claves usan la identidad del objeto: dos
   `Stock.new("META", 100)` distintos son dos acciones diferentes, y el
   rebalanceo podría vender una y comprar la otra. Opciones: igualdad por
   símbolo (`eql?` y `hash`), o exigir una única instancia por acción.
5. **Referencia al hash recibido.** `Portfolio` guarda los hashes sin copiarlos:
   si quien lo llama los modifica después, el portfolio ve el cambio.
   Opciones: `dup.freeze` en el constructor, o dejarlo.
6. **Comisiones y monto mínimo de orden.** Hoy no existen; el rebalanceo puede
   emitir órdenes muy pequeñas. Opciones: umbral mínimo por orden, o costo por
   operación que se descuente del valor total.

## Evals deterministas

- `evals/invariants.rb`: `Invariants.check(holdings, target, orders)` devuelve
  un `Report` con cada invariante y el error máximo de peso. `TOLERANCE = 0`.
- `evals/scenarios.rb`: `SCENARIOS`, casos con `prices`, `holdings`, `target`
  (por símbolo) y `expected` (lista `[lado, símbolo, cantidad]` o una clase de
  error). Las cantidades esperadas se calculan a mano, no con `Portfolio`.
- `evals/evaluation.rb`: construye los `Stock`, corre el rebalanceo, compara
  con lo esperado y genera escenarios aleatorios (`SEED = 42`).
- Justificación y tolerancias para lectores humanos: README.md.
