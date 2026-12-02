# Fintual Portfolio

`Portfolio#rebalance` indica qué acciones vender y comprar para volver a una
distribución objetivo. Las decisiones de diseño y la bitácora TDD están en
[CLAUDE.md](CLAUDE.md).

```sh
rake          # tests unitarios, escenarios e invariantes
bin/verify    # tabla de escenarios, órdenes, invariantes y error de peso
```

## Verificación tipo "evals"

Una eval de LLM existe porque la salida no es determinista y no hay una única
respuesta correcta: se arma un conjunto de casos, se corre el modelo varias
veces y unos *graders* puntúan cada salida. `rebalance` es una función pura y
determinista, así que esas piezas se vuelven verificaciones exactas:

| Eval de LLM | Aquí |
|---|---|
| Casos con respuesta de referencia | `evals/scenarios.rb`: 10 casos nombrados con el resultado esperado, calculado a mano y no con `Portfolio` |
| *Graders* por rúbrica | `evals/invariants.rb`: propiedades que cualquier respuesta correcta cumple, sin conocer la respuesta |
| Conjunto amplio de entradas | 500 portafolios aleatorios con semilla fija (42), reproducibles |
| Puntaje promedio sobre muchas corridas | Pasa o falla; una corrida basta porque no hay varianza |

Las invariantes son: el valor total se conserva, los pesos finales coinciden
con el objetivo, nunca se vende más de lo que se tiene, lo vendido es igual a lo
comprado y un segundo rebalanceo no genera órdenes.

### Decisiones de tolerancia

- **Tolerancia 0.** Todo el cálculo usa `Rational`, así que cualquier
  diferencia es un bug y no ruido numérico. Una tolerancia positiva solo
  escondería errores.
- **Pesos con valor total 0.** Si el portafolio vale 0, los pesos no están
  definidos; el error de peso se considera 0 y el resto de las invariantes se
  verifica igual.
- **Valor conservado y autofinanciado** son algebraicamente equivalentes en este
  modelo, pero se verifican ambos: uno mira el estado final y el otro el flujo
  de órdenes.
- **Precios `Float`.** Quedan fuera del dominio (decisión de usar `Rational`).
  Con `Float`, un portafolio balanceado calcularía órdenes espurias del orden de
  `1e-16` acciones, que el guardrail de cuadratura bloquea; ver "Límites
  conocidos" en CLAUDE.md.

## Guardrails vs. tests

Los tests y las evals corren antes de publicar y demuestran que el código es correcto con los casos que elegimos.
Los guardrails corren en cada llamada a `rebalance`, con datos reales, y bloquean con `Portfolio::GuardrailViolation` cualquier entrada o resultado inválido que los tests no anticiparon.

## Fuera de alcance

Comisiones y monto mínimo por orden. Hoy `rebalance` puede emitir órdenes muy
pequeñas y supone que operar no cuesta nada. Agregarlos obligaría a aceptar
pesos finales inexactos (tolerancia mayor que 0) y a modelar la caja residual,
así que quedan como trabajo futuro: el diseño y cómo cambiarían las
invariantes están en [CLAUDE.md](CLAUDE.md).

## Uso de IA

Usé Claude Code como asistente. La conversación completa está en
[docs/conversacion-claude.txt](docs/conversacion-claude.txt). Las decisiones de
diseño y la revisión del código son mías.
