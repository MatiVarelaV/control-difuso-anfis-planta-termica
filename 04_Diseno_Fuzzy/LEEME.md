# Cómo leer las propuestas existentes

`Borrador_previo/FLC.pdf` propone cinco etiquetas, 25 reglas por motor y control Mamdani incremental. Se usa como base de estudio. No contiene evidencia de un controlador completo ya implementado en el SLX actual.

El PDF menciona archivos LaTeX, figuras, scripts, un P&ID separado y otros borradores que no están en esta carpeta inicial. Esas referencias no significan que dichos archivos se hayan entregado aquí. El nombre de modelo citado por ese PDF también difiere del original disponible.

## Capturas y diferencias

| Hora en el nombre de la captura | Qué contiene |
|---|---|
| 17.31.01 | Croquis con varias estrategias. FV-01 recibe mandos de dos bloques sin una combinación resuelta. |
| 23.01.48 | Topologías del capítulo multivariable. |
| 23.09.14 | Normalización E/D y corrección incremental R·Ts·z. |
| 23.10.31 | Recorte de la estructura con cuatro FLC. |
| 23.12.32 | Compensación térmica y reparto. El reparto simétrico no respeta la ganancia −0,2 de FV-04 en el SLX. |
| 23.58.30 | Otra propuesta: cuatro motores con tres etiquetas y nueve reglas cada uno. |

No mezcles una tabla de nueve reglas con funciones de cinco etiquetas. No confundas Δu con apertura absoluta. No envíes dos órdenes independientes a una válvula sin definir la coordinación.

El alcance inmediato es comprender y justificar decisiones. La simulación posterior permite compararlas.
