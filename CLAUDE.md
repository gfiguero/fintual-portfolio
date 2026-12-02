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
`Portfolio::GuardrailViolation` (ver "Guardrails"). Se prefiere fallar temprano a normalizar en silencio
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
- Dos `Stock` con el mismo símbolo son la misma acción: `==`, `eql?` y `hash`
  dependen solo del símbolo, así que distintas instancias funcionan como la
  misma clave en las posiciones y en la distribución.

### Supuestos menores

- `rebalance` es puro: calcula órdenes y no modifica el portfolio.
- El portfolio guarda copias congeladas de los hashes recibidos: cambios
  posteriores en los originales no lo afectan.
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
7. Distribución que no suma 1 → `ArgumentError` (hoy `GuardrailViolation`).
8. Peso negativo → `ArgumentError` (hoy `GuardrailViolation`).
9. `rebalance` no muta. Pasó sin cambios; se validó con una mutación.

10. Verificador de invariantes (`evals/invariants.rb`). Cada invariante tiene
    un test con órdenes incorrectas que demuestra que la detecta.
11. Diez escenarios como datos (`evals/scenarios.rb`). Todos pasaron sin
    cambios en `Portfolio`.
12. 500 portafolios aleatorios con semilla 42. Todos pasaron.
13. Guardrails en `rebalance` con `Portfolio::GuardrailViolation`. Nueve tests
    en rojo primero (siete nuevos y los dos de `ArgumentError` del constructor).
    El arnés de evals se adaptó: la idempotencia cuenta como fallida si el
    estado resultante viola un guardrail.
14. Igualdad de `Stock` por símbolo. **El test encontró el bug**: con otra
    instancia de META en la distribución, el rebalanceo vendía las 6 META
    poseídas y compraba 4 de la "otra" META, en vez de vender 2.
15. Guardrail de precios distintos para un mismo símbolo. Antes se usaba en
    silencio el precio de la instancia de las posiciones.
16. El constructor guarda `dup.freeze` de los hashes: modificar los originales
    después de construir ya no afecta al portfolio (en rojo pedía vender 37.6
    META). Se eliminaron dos tests de guardrails que modificaban los hashes
    después de construir, porque ese escenario ya no puede ocurrir.
17. Refactor: se quita de `rebalance` la revalidación de distribución y
    cantidades, que desde el ciclo 16 no tenía efecto observable. Los tests no
    cambian y siguen en verde.
18. Test que fija el rechazo de pesos `Float` que no suman exactamente 1
    (`[0.01, 0.29, 0.7]`). Pasó sin cambios; se validó con una mutación (una
    tolerancia de `1e-9` en la suma) que el test detecta.

Los tests que pasan sin cambios en el código (6 y 9) verifican invariantes del
comportamiento ya construido; para no confiar en un test que nunca falló, se
introdujo temporalmente un error en el código y se confirmó que el test lo
detecta.

## Límites conocidos

Decisiones ya tomadas que dejan casos fuera de alcance a propósito.

- **Precios `Float` (decidido: límite documentado).** El cálculo solo es exacto
  con precios `Rational` o enteros. Con `Float`, META a 0.1 y AAPL a 0.2, 3 META
  y 1 AAPL con objetivo 60/40 (ya balanceado) calcularía una venta espuria de
  5.55e-16 META; desde el ciclo 13 el guardrail de cuadratura la bloquea con
  `GuardrailViolation` ("las ventas (5.55e-17) y las compras (0) no cuadran"),
  así que con `Float` `rebalance` puede fallar en vez de responder. Se descartaron, por
  ahora, convertir con `current_price.to_r` y redondear cantidades con una
  tolerancia mayor que 0; ambas cambian el diseño. Los escenarios y los
  portafolios aleatorios usan solo precios `Rational`.
- **Pesos `Float` (decidido: se rechazan si no suman exactamente 1).** La suma
  de la distribución se compara sin tolerancia, así que algunos pesos `Float`
  que "deberían" sumar 1 se rechazan con `GuardrailViolation`: por ejemplo
  `[0.01, 0.29, 0.7].sum` es `0.9999999999999999`. Es coherente con la
  tolerancia 0 del resto del proyecto: los pesos se expresan como `Rational`
  (`2/5r`) o enteros. Se descartaron aceptar una tolerancia (p. ej. `1e-9`) y
  convertir con `rationalize`, porque ambas aceptarían en silencio
  distribuciones que no suman 1. Lo fija un test en
  `test/guardrails_test.rb` (ciclo 18).
- **Solo fracciones de acción** (decisión 1). Operar con acciones enteras
  requeriría una estrategia de redondeo y una tolerancia en las invariantes.

## Guardrails

`rebalance` valida su entrada y su salida y, si algo falla, lanza
`Portfolio::GuardrailViolation` con un mensaje que nombra la acción y los
valores. Nunca corrige: bloquea.

- Entrada, en `Portfolio.new`: la distribución suma 1, ningún peso es
  negativo, ninguna cantidad es negativa. Como el constructor guarda copias
  congeladas de los hashes (ciclo 16), estos datos no pueden cambiar después
  y no hace falta revalidarlos en `rebalance` (se quitó en el ciclo 17).
- Entrada, solo en `rebalance`: todo precio (de acciones poseídas y objetivo) es
  positivo. El precio se lee al rebalancear porque cambia en el tiempo.
- Entrada, solo en `rebalance`: si una acción aparece con instancias distintas
  en las posiciones y en la distribución (mismo símbolo), ambas deben tener el
  mismo precio. Si no, no hay forma de saber cuál usar.
- Salida: ninguna venta supera lo que se tiene, y el valor vendido es igual al
  comprado (exacto, tolerancia 0).
- Los guardrails de salida no se pueden activar con la API pública mientras el
  cálculo sea correcto: protegen contra bugs futuros. Sus tests usan una
  subclase que reemplaza el método privado `compute_orders` por uno defectuoso.

## Pendiente por decidir

No quedan decisiones pendientes. Ya resueltos: precios no positivos y
cantidades negativas (guardrails, ciclo 13), identidad de `Stock` (igualdad por
símbolo, ciclo 14), precios distintos para un mismo símbolo (guardrail, ciclo
15), referencia a los hashes recibidos (`dup.freeze`, ciclo 16), revalidación
redundante en `rebalance` (quitada, ciclo 17), pesos `Float` (se mantiene el
rechazo; ver "Límites conocidos") y comisiones y monto mínimo de orden (fuera
de alcance; ver "Fuera de alcance").

## Fuera de alcance: comisiones y monto mínimo de orden

Decidido no implementarlo en este ejercicio. Queda como trabajo futuro.

**Por qué importaría.** Hoy `rebalance` puede emitir órdenes muy pequeñas
(p. ej. 0.0003 acciones) cuyo costo supera lo que corrigen, y supone que
operar no cuesta nada. En un sistema real se usa algún umbral (monto mínimo por
orden o bandas: rebalancear solo si la desviación supera un X%) y se
consideran costos de operar, incluidos impuestos por ganancia de capital.

**Por qué no se hizo.** El enunciado no lo pide, el ejercicio apunta a una hora
y ambos rompen decisiones centrales:

- Un monto mínimo deja pesos finales inexactos, así que las invariantes de peso
  necesitarían una tolerancia mayor que 0. Además, omitir una venta pequeña
  puede dejar sin financiar una compra: habría que modelar la caja residual,
  que se descartó en la decisión 2.
- Las comisiones rompen "vendido = comprado" (pasa a ser vendido = comprado +
  comisiones) y crean una dependencia circular: la comisión depende del tamaño
  de la orden y el tamaño depende de la caja que queda tras comisiones. Con una
  comisión proporcional se resuelve de forma exacta, pero cambia el modelo.

**Cómo se haría.** Lo más simple sería un parámetro opcional
`min_trade_value:` con valor por defecto 0, que no cambia el comportamiento
actual. Antes habría que decidir qué hacer con la caja que queda al omitir
órdenes y redefinir las invariantes: error de peso acotado por el mínimo y caja
residual explícita en el autofinanciamiento.

## Evals deterministas

- `evals/invariants.rb`: `Invariants.check(holdings, target, orders)` devuelve
  un `Report` con cada invariante y el error máximo de peso. `TOLERANCE = 0`.
- `evals/scenarios.rb`: `SCENARIOS`, casos con `prices`, `holdings`, `target`
  (por símbolo) y `expected` (lista `[lado, símbolo, cantidad]` o una clase de
  error). Las cantidades esperadas se calculan a mano, no con `Portfolio`.
- `evals/evaluation.rb`: construye los `Stock`, corre el rebalanceo, compara
  con lo esperado y genera escenarios aleatorios (`SEED = 42`).
- Justificación y tolerancias para lectores humanos: README.md.
