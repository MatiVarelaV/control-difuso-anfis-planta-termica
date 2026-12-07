# Fuzzy desde cero, con una planta térmica

Esta guía te lleva desde el problema de controlar temperatura hasta el cálculo de una acción difusa. Los números de los ejemplos sirven para aprender: no son consignas autorizadas ni parámetros identificados de la planta real.

## 1. El problema antes de hablar de fuzzy

Imagina un estanque con agua. Quieres mantenerla a 50 °C. El sensor marca 45 °C y puedes actuar sobre el calentamiento.

Un controlador hace repetidamente lo siguiente: recibe la medición, la compara con lo que quieres y calcula una acción. La planta responde a esa acción. El sensor vuelve a medir y el ciclo continúa.

| Nombre | Símbolo | Ejemplo |
|---|---|---|
| Referencia, consigna o setpoint | r o SP | 50 °C, lo que quieres |
| Variable medida | y o PV | 45 °C, lo que tienes |
| Error | e = r − y | +5 °C, lo que falta |
| Mando de control | u | Apertura solicitada a una válvula |
| Perturbación | d | Algo que modifica la temperatura, como una entrada fría |

Con `e = r − y`, un error positivo significa que falta temperatura. Un error negativo significa que sobra. El error cero significa que la medición coincide con la referencia.

El objetivo del control no es abrir siempre más la válvula. Es mantener la variable cerca de la referencia pese a los cambios del proceso.

## 2. Por qué el error solo no cuenta toda la historia

Considera dos situaciones con referencia 50 °C y medición 45 °C:

- Caso A: hace un segundo había 44 °C. Ahora hay 45 °C. La temperatura está subiendo y se acerca a la referencia.
- Caso B: hace un segundo había 46 °C. Ahora hay 45 °C. La temperatura está bajando y se aleja de la referencia.

Ambos tienen error +5 °C, pero conviene actuar de manera distinta. En A puedes moderar el aumento del calentamiento. En B probablemente necesitas aumentarlo más.

Por eso muchos controladores difusos usan **error y tendencia del error**.

```
e[k] = r[k] − y[k]
Δe[k] = e[k] − e[k−1]
derivada aproximada = Δe[k] / Ts
```

`k` es el número de muestra. `Ts` es el tiempo entre muestras. Si mides cada segundo, Ts = 1 s.

En A: el error pasó de 6 a 5 °C. Su derivada es −1 °C/s. En B pasó de 4 a 5 °C: +1 °C/s.

**Con referencia constante, derivada del error negativa significa que la temperatura aumenta.** Si cambias la referencia, la derivada del error también cambia por ese salto. Por eso hay que declarar cómo se cambia la consigna y cómo se filtra el ruido.

`Δe` y `Δe/Ts` no son intercambiables: el primero se mide en °C y el segundo en °C/s. Tu borrador usa derivada filtrada.

## 3. Qué aporta la lógica difusa

Una decisión rígida podría decir: «si el error supera 5 °C, aumentar mucho el calentamiento». Pasar de 4,99 a 5,01 °C cambia bruscamente la decisión.

La lógica difusa permite describir un valor con grados: el error puede ser parcialmente «cercano a cero» y parcialmente «positivo pequeño». Las reglas participan según esos grados.

La pertenencia se escribe `μ` y toma valores entre 0 y 1:

- μ = 0: el valor no pertenece a esa etiqueta.
- μ = 1: pertenece completamente.
- μ = 0,5: pertenece con grado intermedio.

**Pertenencia no significa probabilidad.** «Positivo pequeño con grado 0,5» no significa que haya un 50 % de probabilidad de que el error sea positivo. El error ya lo mediste; estás describiendo cómo encaja en una etiqueta elegida por ti.

## 4. Las etiquetas y sus funciones de pertenencia

Una etiqueta necesita una función que diga su grado para cada número. Puedes usar triángulos, trapecios u otras formas. La elección y el ancho forman parte del diseño.

El borrador `FLC.pdf` usa estas cinco etiquetas:

| Etiqueta | Significado |
|---|---|
| NB | Negativo grande |
| NS | Negativo pequeño |
| Z | Cero o cercano a cero |
| PS | Positivo pequeño |
| PB | Positivo grande |

NB y PB vienen de *negative big* y *positive big*. No son nombres de sensores.

Para comparar entradas con unidades distintas, primero se normalizan:

```
en = limitar(e/E, −1, 1)
dn = limitar(derivada_filtrada/D, −1, 1)
```

`E` indica qué error alcanza el extremo del universo difuso. `D` hace lo mismo para la tendencia. «Limitar» significa que un valor mayor que 1 se reemplaza por 1, y uno menor que −1 por −1.

Ejemplo didáctico: E = 10 °C. Un error de +2,5 °C se convierte en en = +0,25. Un error de +15 °C se limita a en = +1.

Los cinco centros propuestos son −1, −0,5, 0, +0,5 y +1. Entre centros vecinos las pertenencias se superponen linealmente. Con en = +0,25:

```
μZ = 0,50
μPS = 0,50
μNB = μNS = μPB = 0
```

Esto significa: «el error está a mitad del camino entre cero y positivo pequeño». Estas pertenencias suman uno por la forma específica de esta partición. No es un requisito universal de todos los conjuntos difusos.

No confundas tres rangos: el rango del sensor, el rango físico del error y el universo normalizado del fuzzy. E = 10 °C no dice que el sensor mida solamente hasta 10 °C.

## 5. Las reglas: expresar decisiones físicas

Una regla tiene antecedentes y un consecuente:

> SI el error es positivo grande Y su derivada es positiva grande, ENTONCES la corrección es positiva grande.

En palabras: falta mucha temperatura y la situación empeora; conviene aumentar la demanda de calentamiento.

Otro ejemplo:

> SI el error es positivo pequeño Y su derivada es negativa pequeña, ENTONCES la corrección es cero.

Falta un poco, pero la temperatura ya sube. Esa regla propone mantener la corrección acumulada. No es una ley física: es una decisión inicial que después se valida y ajusta.

Con dos entradas y cinco etiquetas en cada una, una tabla completa tiene 5 × 5 = **25 reglas**. Con tres etiquetas por entrada tendría 9. Ambas opciones existen en tus materiales porque son diseños distintos.

## 6. Fusificación: pasar de números a grados

La fusificación evalúa las funciones de pertenencia para los valores actuales.

Tomemos `en = 0,25` y `dn = −0,125`, usando las cinco funciones anteriores:

| Entrada | Etiquetas activas |
|---|---|
| Error | Z: 0,50; PS: 0,50 |
| Derivada | NS: 0,25; Z: 0,75 |

No se escoge una única etiqueta ganadora. Se conservan todos esos grados y se evalúan las reglas que corresponden.

## 7. Inferencia Mamdani: activar y combinar reglas

Mamdani es una forma de hacer inferencia difusa. El borrador elige AND mínimo, implicación mínimo y agregación máximo. Son decisiones de diseño compatibles con el material del curso; el enunciado no impone esos operadores.

Hay tres operaciones distintas:

1. **AND:** para una regla con dos condiciones, toma el menor de sus grados. Si μA = 0,50 y μB = 0,25, la activación es α = 0,25.
2. **Implicación:** recorta la función de pertenencia de la salida a la altura α. No la transforma todavía en un mando numérico.
3. **Agregación:** combina las salidas recortadas tomando, en cada punto del eje de salida, la mayor altura.

Con la tabla del borrador, el ejemplo activa cuatro reglas:

| Error | Derivada | Activación mínima | Salida de la regla |
|---|---|---:|---|
| Z | NS | 0,25 | NS |
| Z | Z | 0,50 | Z |
| PS | NS | 0,25 | Z |
| PS | Z | 0,50 | PS |

El conjunto agregado contiene NS recortado a 0,25, Z recortado a 0,50 y PS recortado a 0,50. Las dos reglas con salida Z no se suman: la agregación usa el máximo.

## 8. Desfusificación: obtener un número

La válvula necesita una orden numérica. El método del centroide busca el centro de área del conjunto agregado:

```
z = integral(v · μagregada(v)) / integral(μagregada(v))
```

`v` recorre el eje de salida normalizada entre −1 y +1. `z` es un único número. En una implementación numérica puedes aproximar las integrales con una malla.

Para las funciones y las cuatro reglas del ejemplo, el resultado es aproximadamente **z = 0,09375**. Ese valor está calculado para esta propuesta particular, no medido en la planta.

No calcules el centroide promediando simplemente NB, NS, Z, PS y PB. Tampoco basta promediar las alturas: hay que considerar el área agregada.

## 9. La salida puede ser una posición o un incremento

Esta es una decisión esencial del diseño:

| Tipo | Significado de la salida |
|---|---|
| Mando absoluto | «Solicitar esta apertura». |
| Corrección incremental | «Aumentar o reducir el mando que ya existe». |

Tu borrador es incremental:

```
Δb[k] = R · Ts · z[k]
b[k] = b[k−1] + Δb[k]
```

`b` guarda la corrección acumulada. `R` escala la velocidad de cambio. Para un ejemplo aislado sin feedforward, el mando puede obtenerse limitando `b` al rango permitido.

Ejemplo didáctico: b anterior = 30 %, R = 1 punto porcentual/s, Ts = 1 s y z = 0,09375. El nuevo valor sería 30,09375 %, antes de aplicar otras limitaciones.

**Si z = 0, el incremento es cero y se conserva el mando anterior.** No significa que la válvula se cierre. Un estanque puede necesitar calentamiento permanente aunque su error sea cero.

«Puntos porcentuales» mide una diferencia entre porcentajes: pasar de 30 % a 31 % es aumentar 1 punto porcentual.

## 10. Qué significa sintonizar

Sintonizar es ajustar el comportamiento del controlador. No basta con que las reglas suenen razonables.

| Parámetro | Qué cambia |
|---|---|
| E | Con E menor, el mismo error activa etiquetas más extremas. |
| D | Con D menor, la misma tendencia tiene más peso y también puede notarse más el ruido. |
| R | Con R mayor, la corrección acumulada cambia más rápido. |
| Ts | Cuándo actualizas el controlador y cómo calculas la derivada. |
| Filtro | Cuánto suavizas la tendencia y cuánto retraso añades. |

También puedes modificar reglas y funciones de pertenencia. Haz cambios controlados y compara pruebas equivalentes; si cambias todo a la vez, será difícil saber qué ayudó.

Si el mando llega a su límite y sigues acumulando correcciones, el acumulador puede crecer sin efecto físico. Después tardará en recuperarse. El tratamiento de ese problema se llama **anti-windup**: el diseño debe impedir esa acumulación o ajustar el estado al mando realmente aplicado.

## 11. Qué falta para pasar de un fuzzy a un controlador completo

El motor difuso es solo una parte. El lazo completo necesita mediciones, cálculo del error, tratamiento de la tendencia, normalización, inferencia, desfusificación, escala, acumulación si corresponde, límites y conexión con la planta.

```mermaid
flowchart LR
    R[Temperatura deseada] --> E[Error y tendencia]
    Y[Temperatura medida] --> E
    E --> N[Normalización]
    N --> F[Pertenencias y reglas]
    F --> C[Centroide]
    C --> A[Escala, acumulación y límites]
    A --> P[Planta térmica]
    P --> Y
```

Una tabla de reglas no demuestra estabilidad ni buen seguimiento. Para evaluar el diseño debes simularlo, observar la temperatura y los mandos, cambiar la referencia y aplicar perturbaciones. Eso corresponde al desarrollo posterior.

## 12. Conexión con tus archivos

Lee ahora [Diseño de tu planta](02_Diseno_de_tu_planta.md). Ahí aparecen los nombres LT_01, TT_01, FT_01 y FV_01...04, y se explica por qué el proyecto requiere coordinar varios lazos.

Fuentes de estudio: capítulos 1 y 2 en `02_Teoria_Fuzzy`; `FLC.pdf`, pp. 3–7, como propuesta previa. Para los pasos de inferencia y el centroide: [MathWorks, Fuzzy Inference Process](https://www.mathworks.com/help/fuzzy/fuzzy-inference-process.html) y [Mamdani FIS](https://www.mathworks.com/help/fuzzy/mamfis.html), consultados el 23/09/2026. El ejemplo numérico reproduce las definiciones del borrador local.
