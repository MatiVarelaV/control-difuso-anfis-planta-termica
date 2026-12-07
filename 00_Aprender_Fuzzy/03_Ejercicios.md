# Ejercicios para comprobar que entendiste

Haz primero los cálculos sin mirar las respuestas. Las escalas son didácticas, no ajustes para operar la planta.

## Preguntas

1. Referencia 50 °C, medición 46 °C. ¿Cuál es el error y qué significa su signo?
2. Un segundo después la medición es 47 °C y la referencia sigue en 50 °C. ¿Cuál es la derivada aproximada del error? ¿La temperatura se acerca o se aleja?
3. Con E = 10 °C, ¿cuánto vale en para errores +2,5 °C y +15 °C?
4. Con los centros −1, −0,5, 0, 0,5 y 1, ¿qué etiquetas se activan para en = 0,25? ¿Esos grados son probabilidades?
5. Una regla combina μA = 0,6 y μB = 0,2 mediante AND mínimo. ¿Cuál es su activación?
6. Dos reglas producen la misma etiqueta de salida con alturas 0,3 y 0,7. Con agregación máximo, ¿se obtiene altura 1 o 0,7?
7. En un controlador incremental, el mando acumulado es 35 % y z = 0. ¿Qué pasa con el mando?
8. Con R = 0,5 puntos porcentuales/s, Ts = 1 s y z = 0,2, ¿cuál es el incremento? Si el mando era 35 %, ¿cuál sería el siguiente antes de otras restricciones?
9. ¿Cuántas reglas tiene una base completa con dos entradas y cinco etiquetas en cada una? ¿Y con tres etiquetas?
10. Si u1 aumenta 10 unidades, ¿qué cambio de u3 compensa su efecto en v = u3 − 0,2u4 − 0,4u1, manteniendo u4?
11. Para demanda térmica w = −10, ¿qué apertura de FV_04 corresponde al repartidor del borrador?
12. ¿Por qué el motor de un lazo SISO puede tener error y derivada como entradas?
13. ¿Qué diferencia hay entre `FLC.pdf` y `plantatermicav1.slx`?
14. ¿Una tabla de reglas razonable demuestra que el sistema será estable?

## Respuestas explicadas

1. e = 50 − 46 = +4 °C. Falta temperatura.
2. El error pasa de 4 a 3 °C. Derivada = (3 − 4)/1 = −1 °C/s. Se acerca por debajo de la referencia.
3. +0,25 y +1, respectivamente. El segundo valor se limita al extremo.
4. Z = 0,5 y PS = 0,5. Son grados de pertenencia, no probabilidades.
5. α = 0,2. AND mínimo conserva el grado menor.
6. 0,7. La agregación máximo no suma alturas de reglas.
7. Δb = 0. Se conserva 35 %, si no cambian otras contribuciones o limitaciones.
8. Δb = 0,5 × 1 × 0,2 = 0,1 punto porcentual. El siguiente sería 35,1 %.
9. 25 y 9. Es el producto del número de etiquetas de cada entrada.
10. +4 unidades de u3, si las escalas son las del modelo y no hay límites que lo impidan. Es compensación ideal del término combinado.
11. u4 = 10/0,2 = 50 y u3 = 0. Una apertura de 10 solo produciría −2 unidades equivalentes.
12. SISO describe la relación entre una acción manipulada y una variable controlada del proceso. Error y derivada son dos antecedentes calculados para el motor.
13. El PDF es una propuesta de diseño. El SLX contiene la planta y comunicación OPC, sin controlador difuso implementado.
14. No. Faltan análisis y validación dinámica con la planta/modelo, límites, muestreo e interacciones.

## Un ejercicio de diseño, sin una única respuesta

Explica con tus palabras qué harías cuando la temperatura todavía está por debajo de la referencia pero sube rápidamente. Después identifica una regla que represente esa decisión. Aclara si hablas de apertura absoluta o incremento.

Una respuesta inicial razonable es moderar el incremento del calentamiento para evitar pasarse. Qué tan fuerte debe ser esa moderación depende de la dinámica y la sintonía. Ese es precisamente el trabajo de diseño y validación.
