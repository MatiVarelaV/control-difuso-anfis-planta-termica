# Cómo diseñar el controlador de tu planta

La pregunta central del diseño es: **¿qué información utilizaré para decidir cada acción sobre la planta?** Esta guía conecta los conceptos de [Fuzzy desde cero](01_Fuzzy_desde_cero.md) con los archivos del grupo 5. Lee antes [cómo funciona la planta](00_Como_funciona_la_planta.md), que incorpora tus dos carpetas del laboratorio anterior.

Distinguimos tres niveles de evidencia: lo que pide el enunciado, lo que efectivamente contiene Simulink y lo que propone el borrador `FLC.pdf`. Una propuesta escrita todavía debe validarse.

## Paso 1. Definir los objetivos del proceso

La planta combina nivel, temperatura y caudal. El proyecto pide un sistema multivariable con anticipación y un controlador SISO de flujo. La propuesta previa usa:

| Objetivo | Medición | Acción propuesta |
|---|---|---|
| Mantener nivel | LT_01 | Alimentación FV_01, coordinada con otras acciones |
| Mantener temperatura | TT_01 | Demanda térmica repartida entre FV_03 y FV_04 |
| Mantener caudal de descarga | FT_01 | FV_02 |

Según el borrador y el esquema del enunciado, FV_01 corresponde a alimentación fría, FV_02 a descarga, FV_03 al circuito caliente y FV_04 a la chaqueta de enfriamiento. La correspondencia exacta de instrumentos y unidades debe cotejarse con el plano y el equipo. No basta interpretar las siglas para certificar una conexión.

Las consignas, límites operativos y escalas reales todavía se deben definir. Los 50 °C de la guía didáctica no son una consigna indicada por el profesor.

**Decisión que debes justificar:** qué variable controla cada lazo y qué mando tiene disponible.

## Paso 2. Entender por qué las variables están acopladas

Si entra más agua fría, puede subir el nivel y bajar la temperatura. Si aumenta la descarga, cambia el caudal de salida y baja el nivel. Una misma acción puede afectar más de una medición.

Esto explica el control multivariable. No basta escribir «MIMO» sobre dos bloques independientes: hay que explicar cómo se tratarán esos cruces.

| Término | Qué cuenta |
|---|---|
| SISO del proceso | Una variable manipulada y una variable controlada en el lazo considerado. |
| MISO | Varias entradas y una salida, aclarando qué sistema se está describiendo. |
| MIMO | Varias entradas y varias salidas. |

Un lazo de caudal puede llamarse SISO porque relaciona FV_02 y FT_01, aunque su **motor difuso** reciba dos antecedentes, error y derivada. No son dos sensores independientes del proceso.

**Decisión que debes justificar:** qué interacciones incluirás y cómo evitarás que dos controladores den órdenes contradictorias a una válvula.

## Paso 3. Leer el modelo que ya tienes

El original está en `03_Planta_Termica/Modelo_original/plantatermicav1.slx`.

Su recorrido general es:

```
Servidor OPC: FV_01, FV_02, FV_03, FV_04
             |
         modelo de la planta
             |
Servidor OPC: LT_01, FT_01, TT_01
```

OPC UA es la comunicación que permite intercambiar mandos y mediciones con otro programa o controlador. El nombre del servidor guardado es `FLC`; ese nombre no demuestra que haya un fuzzy dentro del modelo.

### Temperatura

Definiendo u1 = FV_01, u3 = FV_03 y u4 = FV_04, el modelo forma:

```
v = u3 − 0,2·u4 − 0,4·u1
G(s) = 2 / (80s + 1)
```

Después agrega un retardo de 0,2, ruido y una saturación de medición. En el bloque se configura salida inicial 18. No hay una suma permanente de temperatura ambiente de 18 °C.

Para leer la dinámica sin empezar por Laplace:

- El número 2 es la ganancia de régimen permanente de esa combinación de entradas, según las escalas del modelo.
- El 80 es la constante de tiempo: expresa una respuesta lenta. Para un escalón ideal, aproximadamente en una constante de tiempo se recorre el 63 % del cambio final, aparte del retardo.
- El retardo desplaza el inicio de la respuesta.
- El ruido hace variar la medición y complica usar su derivada directamente.

Consecuencias comprobadas del diagrama: FV_03 aumenta temperatura; FV_04 y FV_01 la disminuyen, si se mantiene lo demás. FV_02 no tiene una ruta térmica directa en esta versión simplificada.

### Nivel y flujo

El balance interno es:

```
balance = 1,433·Qe + u3 − Qs
dinámica del estanque = 1 / (96,211·s)
```

Qe viene del modelo de FV_01. Qs viene del modelo de FV_02 y alimenta la medición FT_01. Un integrador significa que el nivel acumula la diferencia entre entradas y salidas. Si entra más de lo que sale, sigue aumentando.

Los coeficientes se transcriben del archivo. No se les asignan unidades geométricas sin documentación.

**Limitación que sí debes entender:** el P&ID del laboratorio anterior muestra una recirculación: devuelve agua que ya salió del estanque y no añade masa neta si se desprecia acumulación en tuberías. El SLX suma u3 como una entrada nueva al balance. `FLC.pdf` lo declara como simplificación. Debe aclararse si el diseño de este hito conserva ese modelo didáctico o debe corregir el balance físico; su equivalencia con la planta real queda por validar.

Para el detalle técnico consulta `03_Planta_Termica/Diagnostico_del_modelo.md` después de comprender lo anterior.

## Paso 4. Elegir una estructura de controlador

Como base de estudio usamos la propuesta ya desarrollada en `FLC.pdf`, sin convertirla en una exigencia del curso:

- Un FLC de nivel y otro de temperatura, coordinados y con anticipación.
- Un FLC de flujo, con consigna independiente y mando sobre FV_02.
- Cada motor recibe error y derivada filtrada, usa cinco etiquetas y 25 reglas, y entrega una corrección incremental.
- Inferencia Mamdani con mínimo para AND e implicación, máximo para agregación y centroide para desfusificación.

Mamdani permite expresar las salidas de las reglas con etiquetas lingüísticas. Sugeno usa consecuentes constantes o funciones de las entradas y combina sus valores de otra manera. No mezcles ambas formulaciones en el mismo cálculo sin explicar el cambio.

Otra captura propone cuatro FLC de nueve reglas con compensaciones cruzadas. Es una alternativa de arquitectura. Primero entiende la propuesta anterior; después puedes comparar complejidad y comportamiento.

**Decisión que debes justificar:** qué estructura eliges, qué ventajas esperas y qué queda por probar.

## Paso 5. Diseñar entradas y funciones de pertenencia

Para cada variable j:

```
e_j = referencia_j − medición_j
d_raw = (e_j[k] − e_j[k−1]) / Ts_j
d_filtrada = α·d_filtrada_anterior + (1−α)·d_raw
en = limitar(e_j/E_j, −1, 1)
dn = limitar(d_filtrada/D_j, −1, 1)
```

El filtro del borrador usa `α = τf/(τf + Ts)`. Una constante de filtro mayor suaviza más y retrasa más la tendencia.

Para en, dn y la salida normalizada se proponen estas funciones triangulares con extremos tipo hombro:

| Etiqueta | Puntos (inicio, centro, final) |
|---|---|
| NB | (−1, −1, −0,5) |
| NS | (−1, −0,5, 0) |
| Z | (−0,5, 0, 0,5) |
| PS | (0, 0,5, 1) |
| PB | (0,5, 1, 1) |

En los extremos hay pertenencia completa en −1 y +1. Como las entradas se limitan a ese intervalo, también quedan cubiertos los valores físicos que exceden las escalas elegidas.

Para aprender el caso térmico, `FLC.pdf` propone E_T = 10 °C, D_T = 0,5 °C/s, Ts_T = 1 s, filtro τf_T = 5 s y R_T = 0,25 puntos porcentuales/s. Son valores iniciales, **no una sintonía validada**.

**Decisión que debes justificar:** por qué esas escalas distinguen errores pequeños y grandes relevantes para tu planta. Para confirmarlas necesitas respuestas del proceso y pruebas.

## Paso 6. Completar y explicar las reglas

Esta es la tabla inicial de 25 reglas de `FLC.pdf`. Las filas son el error, las columnas la derivada filtrada, y cada celda es la etiqueta de corrección z.

| e / d | NB | NS | Z | PS | PB |
|---|---|---|---|---|---|
| NB | NB | NB | NB | NS | Z |
| NS | NB | NB | NS | Z | PS |
| Z | NB | NS | Z | PS | PB |
| PS | NS | Z | PS | PB | PB |
| PB | Z | PS | PB | PB | PB |

Se construye asignando índices −2, −1, 0, 1 y 2, sumando el índice de fila y columna, y limitando el resultado a [−2,2]. Esto organiza las decisiones iniciales; no es una demostración de que el controlador funcionará bien.

Tres celdas que debes poder explicar:

1. **PB/PB → PB:** falta mucho y el error empeora. Aumentar la demanda.
2. **PS/NS → Z:** falta poco y está corrigiéndose. Mantener la corrección acumulada.
3. **Z/Z → Z:** cerca de la referencia y sin tendencia. Mantener la acción acumulada que sostiene el equilibrio.

Cuando las entradas no caen exactamente en los centros, varias reglas actúan juntas. Por eso la salida numérica no es simplemente la etiqueta de una celda.

**Decisión que debes justificar:** el sentido físico de las reglas y el signo de la acción. Aumentar una válvula de enfriamiento no tiene el mismo efecto que aumentar calentamiento.

## Paso 7. Convertir la salida en mandos

Primero calculas z con inferencia y centroide. Después escalas y acumulas:

```
Δb_T = R_T · Ts_T · z_T
b_T_pre = b_T_anterior + Δb_T
```

La corrección térmica no se envía con el mismo signo a las dos válvulas. El borrador define una demanda térmica equivalente `w` y un repartidor:

```
w = limitar(0,4·u1 + b_T_pre, −20, 100)
u3 = máximo(w, 0)
u4 = máximo(−w/0,2, 0)
```

Esto supone que el controlador impone mandos de 0 a 100 y usa las escalas del SLX. Con w = +10, u3 = 10 y u4 = 0. Con w = −10, u3 = 0 y u4 = 50, porque `−0,2·50 = −10`.

Una captura propone abrir enfriamiento con la misma magnitud que w negativo. Eso no respeta la ganancia −0,2 del modelo. Por esa razón las capturas quedaron identificadas como alternativas para revisar.

Los límites de medición TT = 0...1000 o LT = 0...105 que aparecen en Simulink no certifican rangos seguros del equipo. En el SLX FV_03 y FV_04 no tienen saturación local de entrada; los límites de mando de esta propuesta deben implementarse explícitamente.

**Decisión que debes justificar:** qué representa z, qué acumulas, cómo repartes la demanda y qué haces ante límites. En una implementación completa también se sigue el mando realmente aplicado para evitar windup y saltos al cambiar de modo.

## Paso 8. Agregar anticipación y coordinación

La realimentación corrige después de observar un error. El *feedforward* o anticipación utiliza una perturbación medida o una acción conocida para compensar su efecto esperado.

En la rama térmica, u1 entra con −0,4. Si u1 aumenta 10 unidades, el término frío cambia −4. Aumentar u3 en 4 compensa idealmente ese cambio **dentro de la combinación del modelo**, antes de límites y con los otros términos constantes.

Por eso aparece +0,4·u1 en la demanda térmica del borrador. El FLC térmico sigue corrigiendo el error que quede. Esa igualdad no demuestra compensación exacta en el equipo real.

En nivel, la propuesta utiliza el caudal de descarga para anticipar la alimentación necesaria, considerando además la entrada caliente simplificada. Antes hay que convertir las señales a unidades compatibles. No puedes restar directamente porcentajes de caudales con escalas diferentes ni asumir que porcentaje de válvula equivale a porcentaje de caudal.

**Decisión que debes justificar:** qué señal usas para anticipar, de dónde viene la relación de compensación y qué ocurre si el actuador no puede proporcionar lo pedido.

## Paso 9. Planear la validación

La primera entrega pide el borrador. Para desarrollar el diseño después, una secuencia útil es:

1. Crear una copia de trabajo del SLX y preparar entradas/salidas locales para una simulación autónoma. El original usa OPC y tiempo final infinito.
2. Revisar unidades y fijar un punto de operación compatible con nivel, temperatura y flujo.
3. Probar pequeños cambios de cada mando y registrar qué mediciones cambian.
4. Implementar un motor difuso y comprobar a mano un ejemplo como el de la guía.
5. Cerrar los lazos e incorporar la coordinación de forma gradual.
6. Probar cambios de referencia, perturbaciones y límites con las mismas condiciones para comparar ajustes.

Registra referencia, medición y mando. Evalúa error persistente, sobreimpulso, tiempo para entrar y permanecer en una banda declarada, y cuánto se saturan los actuadores. No inventes resultados para completar una tabla.

ANFIS aparece en el avance posterior. Aprende parámetros a partir de datos; no reemplaza entender entradas, salidas y objetivos. En MathWorks el entrenamiento ANFIS documentado usa sistemas Sugeno de una salida. Por tanto, no debes asumir que entrenará directamente este Mamdani sin adaptar la estrategia. [Documentación de entrenamiento ANFIS](https://www.mathworks.com/help/fuzzy/train-anfis-systems-at-the-command-line.html).

## Paso 10. Tu hoja de decisiones

| Pregunta | Punto de partida | Qué falta justificar |
|---|---|---|
| ¿Qué controlar? | Nivel, temperatura y flujo. | Consignas y restricciones del proceso. |
| ¿Qué señales usar? | LT_01, TT_01 y FT_01. | Unidades y escalas documentadas. |
| ¿Qué arquitectura? | Propuesta coordinada de `FLC.pdf`. | Comparar con alternativas y validar cruces. |
| ¿Qué entra a cada motor? | Error y derivada filtrada. | Ts, filtro, E y D. |
| ¿Qué etiquetas? | Cinco, con solapamiento. | Adecuación a los rangos útiles. |
| ¿Qué reglas? | Tabla de 25 por bloque. | Interpretación y comportamiento simulado. |
| ¿Cómo inferir? | Mamdani min/min/max y centroide. | Explicar un ejemplo completo. |
| ¿Qué sale? | Corrección incremental. | R, acumulación, límites y seguimiento. |
| ¿Cómo anticipar? | Cruces explícitos del modelo. | Conversiones, factibilidad y calibración. |
| ¿Cómo demostrarlo? | Plan de pruebas. | Resultados de simulaciones ejecutadas. |

Fuentes: enunciado p. 1; capítulo 2 pp. 1–2; `FLC.pdf` pp. 1–10 como borrador; inspección estática del SLX actual. El artículo PID/MPC de la carpeta de referencias ofrece contexto de modelación de un estanque calentado, pero no identifica esta planta ni fija los parámetros de tu fuzzy.
