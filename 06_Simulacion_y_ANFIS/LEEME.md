# Trabajo de simulación posterior

Guarda aquí las copias de trabajo del modelo, los controladores `.fis`, scripts `.m` y datos de entrenamiento/validación. Aún no se generó ni ejecutó un controlador completo.

Empieza creando una copia del SLX original y definiendo una simulación autónoma con tiempo final finito. El archivo original usa OPC UA. Documenta si mantienes su aproximación de FV-03 como entrada al nivel o ajustas el modelo a la recirculación física.

Un orden útil para los futuros archivos es `Modelos`, `Controladores`, `Scripts` y `Datos`. Créalo cuando exista material para guardar. No mezcles datos de entrenamiento y validación de ANFIS.

## Identificación con datos reales (12-10-2026)

Los CSV originales están en `Datos de la planta` (raíz del proyecto) y no se modifican.

| Archivo | Qué hace |
|---|---|
| `Scripts/importar_tendencia.m` | Lee un CSV del PLC en cualquiera de sus dos formatos y corrige los decimales dañados por Excel. |
| `Scripts/unir_tendencias.m` | Junta dos tendencias grabadas en paralelo usando su hora de inicio. |
| `Scripts/paso1_importar_datos.m` | Importa todo y genera `Datos/ensayos.mat`. |
| `Scripts/paso2_modelo_flujo.m` | Modelo ANFIS de FT_01 con FV_02; guarda `Modelos/anfis_flujo.*` y `08_Resultados/modelo_flujo.png`. |
| `Scripts/paso3_modelo_nivel.m` | Nivel como integrador: ANFIS para la curva de FV_01, un coeficiente `c4` para lo que le quita FV_04 y un coeficiente `kq` para FT_01; guarda `Modelos/anfis_nivel.mat` y `08_Resultados/modelo_nivel.png`. |
| `Scripts/paso4_modelo_temperatura.m` | Temperatura como balance de mezcla: ANFIS para la curva de FV_03 y constantes `Tc`, `Th`, `h0`, `ka`, retardo; usa el modelo de nivel. Guarda `Modelos/anfis_temperatura.mat` y `08_Resultados/modelo_temperatura.png`. |
| `Scripts/paso5_feedforward.m` | Calcula el FF de nivel y el de temperatura invirtiendo las curvas de FV_01 y FV_03; guarda las tablas en `Modelos/ff.mat` y `08_Resultados/feedforward.png`. |
| `Scripts/paso6_armar_simulink.m` | Crea desde cero `Modelos/planta_anfis.slx` (la planta sola) y `Modelos/lazo_ff.slx` (planta + FF + dos PI de prueba donde van los FLC). |
| `Scripts/paso7_probar_simulink.m` | Compara la planta de Simulink con ensayos reales y simula el lazo con y sin FF; guarda `08_Resultados/simulink_planta.png` y `simulink_ff.png`. |
| `Modelos/cargar_modelos.m` | Deja en el workspace los FIS, constantes y tablas. Los modelos de Simulink lo ejecutan solos al iniciar. |

Los pasos se ejecutan en orden: cada uno usa lo que guardó el anterior. FV_04 entra al modelo de nivel (y por ahí al agua fría de la temperatura, al FF y a Simulink). La condición de trabajo acordada es FV_04 fija en 30 %: es el valor por defecto de la variable `FV04`.

`paso6` vuelve a crear los `.slx` desde cero. Si ya reemplazaste los PI de prueba por tus FLC, guarda tu versión con otro nombre antes de ejecutarlo de nuevo.

La carpeta `slprj` y los archivos `.slxc` que aparecen junto a los scripts son caché de Simulink; se pueden borrar sin perder nada.

Los FLC del grupo se simulan en `paso8` como script de MATLAB (traducción del L5X), no en `lazo_ff.slx`; sus PI de prueba siguen ahí solo como referencia.

## Datos nuevos del 13-10-2026

Llegaron 12 CSV nuevos (`E06*`, `nyf_*`, `temp_5_*`, `*_29_09*`) y `nivel_10_09.xlsx`. `paso1` ya los importa (el Excel no).

Estado al 13-10-2026: el modelo de **nivel** se rehízo con esos datos e incluye FV_04. El de **flujo** no se tocó (sigue valiendo). El de **temperatura** se recalculó con el agua fría corregida y con `E06` y `E06A` en el entrenamiento (`E06C` en validación), exigiendo que la curva de FV_03 no baje al abrir más la válvula. En ese modelo `anfis` no mejoró la simulación y se conserva la curva de mínimos cuadrados. Sigue faltando una escalera de FV_03 con todas las señales para fijar bien la zona de 12 a 19 %.

| Archivo | Qué hace |
|---|---|
| `Scripts/ver_efecto_fv04.m` | Muestra con los ensayos `E06*` que FV_04 le quita agua a FV_01 y casi no cambia la temperatura; guarda `08_Resultados/efecto_fv04.png`. |
| `Scripts/ver_entrenamiento_flujo.m` | Muestra el error por época y las funciones de pertenencia antes y después de entrenar el modelo de flujo. |

El mismo día en la tarde llegaron tres Excel: `flujo1.xlsx` y `nivel.xlsx` (10/09) y `Temperatura.xlsx` (13/10). `Scripts/importar_excel.m` los lee y `paso1` los agrega a `ensayos.mat` (37 ensayos). `nivel.xlsx` no se importa porque es una copia de `nivel_10_09.xlsx`. Ninguno se usó todavía para ajustar modelos: `Temperatura.xlsx` no trae FV_01 ni FV_02.

El 14-10-2026 llegó `Datos.rar` con los ensayos `E07`, `E07A`, `E07B`, `E08` y `E09` (13/10, las ocho señales completas; el resto del archivo repite ensayos que ya estaban). `paso1` los importa (42 ensayos en `ensayos.mat`). `E09` es una escalera de FV_03 (0–15 %) con FV_04 = 30 % y el nivel controlado; `E08` mueve FV_04 con FV_01 fija.

El 14-10-2026 se reentrenaron nivel y temperatura con ellos: nivel con `E07A` y `E08` en entrenamiento y `E07`, `E07B` y `E09` en validación; temperatura con `E09` en entrenamiento y `E07`, `E07A`, `E07B` y `E08` en validación. Antes de reentrenar se guardaron los modelos anteriores en `Modelos/versiones/2026-10-13/`. `Scripts/comparar_versiones.m` compara una versión guardada con la actual ensayo por ensayo y guarda `08_Resultados/comparacion_versiones.png`; la versión a comparar se elige en la variable `version` al inicio del script.

Ese mismo día, a pedido, la curva de FV_03 pasó a funciones de pertenencia **triangulares** con calor **cero bajo 11 %**. Con gaussianas, las reglas de aperturas altas "contagiaban" algo de calor a las bajas. La versión justo anterior quedó en `Modelos/versiones/2026-10-14_con_E09/`.

Con los datos nuevos, el modelo de flujo se mantiene (85–93 %; 95 % en `flujo1`). El de nivel anterior fallaba porque no incluía FV_04 (R² de 0,63; con FV_04 sube a 0,91). El de temperatura falla cerca de FV_03 = 14 %, donde la válvula real abre de golpe.

## FLC del PLC simulados (14-10-2026)

`Scripts/paso8_simular_flc.m` simula el programa del PLC (`MainProgram_Program (1).L5X`, en la raíz del proyecto) sobre los modelos de planta, con FV_04 = 30 % y ruido de sensores parecido al real. Las rutinas ST están traducidas una a una (mismos nombres, mismo orden y mismos periodos: flujo 0,1 s, nivel 0,5 s, temperatura 1 s). Los parámetros se leen de la rutina CI del L5X. Si cambian la sintonía y exportan de nuevo, basta con volver a ejecutar el script; si cambian la lógica, hay que actualizar la traducción. No se simula SEGURIDAD.

Hace tres pruebas (consigna de nivel 50→65→50, de temperatura 25→28→25 y de flujo 44→70→44). Cada una se corre con cada fila de `configs`: el L5X tal cual y la sintonía ajustada, con y sin FF térmico. Guarda `Datos/simulacion_flc.mat` y `08_Resultados/flc_prueba_{nivel,temperatura,flujo}.png`. Para probar otra sintonía basta con agregar una fila a `configs` con los parámetros del CI que cambian.

Resultado con el L5X tal cual:
- **Flujo:** sigue la consigna en segundos y sin sobrepaso.
- **Nivel:** sobrepaso de 0,7 % y entra en ±1 % en unos 100 s.
- **Temperatura:** queda oscilando 1,2–1,9 °C pico a pico con periodo de unos 6 min alrededor de 25 °C y no entra nunca en ±0,5 °C. Los ensayos reales en lazo cerrado `E02B` y `Ensayo 02A` también oscilan, con periodo de unos 4 min.
- **Causa de la oscilación:** la zona muerta de la derivada `nbde_t = 0.02` °C/s (1,2 °C/min) anula la derivada el 91 % del tiempo. El FLC queda como un controlador solo integral frente a un retardo de 35–40 s y al codo de FV_03 en 11–14 %.
- **Compensador nivel→temperatura** (`Ku_c = 0.375`): compensa de más; con él, la temperatura se desvía 1,9 °C al subir el nivel y 3,4 °C en la prueba de flujo.
- **FF de nivel:** la tabla `s_n` coincide con el modelo entre FT 0 y 70; encendido, la desviación de nivel en la prueba de flujo baja de 4,4 a 0,4 %.
- **FF térmico:** la tabla `s_t = [10.6 16.35 37.08]` tiene más del doble de pendiente sobre FT 50 que lo que da el modelo (`[11.5 13.9 21.4]` a 25 °C). Encendida tal cual, no mejora la prueba de flujo (3,1–3,3 °C).

Sintonía ajustada probada: `nbde_t = 0.005`, `Ku_c = 0.1` y `sw_ff_n = 1`. La temperatura queda con 0,1–0,4 °C de oscilación y entra en ±0,5 °C en 2–4 min. Agregando `sw_ff_t = 1` con `s_t` del modelo, la desviación en la prueba de flujo baja a 0,6 °C. Se comprobó con las tres versiones del modelo de temperatura (actual, `2026-10-14_con_E09` y `2026-10-13`) y con el doble de ruido en TT_01.

`s_t` vale para una consigna de 25 °C; para otra consigna cambia la pendiente.

## Feedforward y desacopladores: RMSE (paso 9)

La lógica del PLC traducida quedó en `Scripts/simular_plc.m` y la lectura del CI en `Scripts/leer_ci.m`, para que la usen el paso 8 y el paso 9; los resultados del paso 8 no cambiaron.

Nombres usados desde aquí:
- **Feedforward de nivel** (`FF_LT`, `sw_ff_n`, tabla `s_n`): mide la perturbación, FT_01, y abre FV_01.
- **Desacoplador estático** (`FF_TT`, `sw_ff_t`, tabla `s_t`), que en el PLC se llama "FF de temperatura". El agua que sale no cambia la temperatura; la cambia el agua fría que mete el lazo de nivel. Compensar el efecto de un lazo sobre otro es desacoplar.
- **Desacoplador difuso** (`FLC_LT_TT`, `Ku_c`): mueve FV_03 según el error de nivel.

`Scripts/paso9_ff_desacoplador.m` simula un escalón de flujo 44→70→44, con `nbde_t = 0.005`. Calcula el RMSE desde el escalón hasta el minuto 40 y guarda `Datos/ff_desacoplador.mat` y `08_Resultados/ff_desacoplador.png`.

Resultados:

| Variable | Configuración | RMSE |
|---|---|---|
| Nivel | sin feedforward | 0,98 % |
| Nivel | con feedforward | 0,10 % |
| Temperatura (con FF de nivel) | sin desacoplador | 0,46 °C |
| Temperatura (con FF de nivel) | desacoplador difuso solo | 0,48 °C |
| Temperatura (con FF de nivel) | desacoplador estático, tabla `s_t` del PLC | 0,90 °C |
| Temperatura (con FF de nivel) | desacoplador estático, tabla `s_t` del modelo | 0,17 °C |

Con el FF de nivel encendido, el error de nivel queda casi en cero y el desacoplador difuso casi no actúa. El que sirve es el estático, pero con su tabla recalculada.

## Datos del 21-10-2026 (P1 a P10) y reentrenamiento

Llegaron `P1.CSV` a `P10.CSV`, grabados el 21/10 a 500 ms con las 8 señales más `SP_n`. Son todos ensayos de nivel en lazo abierto, de ~5 min:
- FV_03 queda fija en 14 % y FV_02 en 20 %, salvo un escalón a 30 % en P7.
- FV_01 va de 20 a 30 %, con escaleras en P8 y P10.
- FV_04 va de 10 a 40 %, con escalones en P9.

`paso1` los importa (52 ensayos). Antes de reentrenar, los modelos quedaron guardados en `Modelos/versiones/2026-10-15_avance3/`.

Reparto:
- Nivel y temperatura: P2, P3, P6, P8 y P9 en entrenamiento; P1, P4, P5, P7 y P10 en validación.
- La grilla de `paso4` se amplió (Tc desde 15 °C, h0 hasta 85), porque Tc y h0 quedaban en el borde.

| Modelo | Antes | Ahora | Validación |
|---|---|---|---|
| Nivel | c4 0,009; kq 0,495 | c4 0,009; kq 0,496 | error a 60 s 1,35 → 1,33 %; R² 0,91 |
| Temperatura | Th 52; h0 45; ka 2,15 | Tc 16; Th 50; h0 55; retardo 35 s; ka 1,89 | promedio 1,01 → 1,00 °C |

En temperatura:
- La meseta de FV_03 entre 14 y 16 % sube de 9,8 a 11,2 y sigue sin calentar bajo 11 %.
- Mejoran mucho los ensayos del 21/10 (P1 1,10 → 0,81 °C; P4 0,55 → 0,29; P10 0,57 → 0,34).
- Empeoran algunos días antiguos (29/09 1,99 → 2,63; E04A 1,89 → 2,43).

El modelo de flujo no se reentrenó. Con P7 ajusta 79,5 %: en régimen da 58,0 contra 60,2 medido con FV_02 en 30 %.

`simular_plc.m` ahora calcula la planta con tablas en vez de `evalfis`/`interp1`. El ANFIS de flujo usa AND = producto, así que es lineal en FT(k−1) para cada FV_02. Da los mismos resultados (diferencias de ~1e-5) y es 9 veces más rápido.

### Validación cruzada por día y modelo final con todos los datos

`Scripts/paso4b_validacion_por_dia.m` deja afuera un día de ensayos a la vez y compara dos modelos en ese día, que ninguno vio:
- **A:** entrenado con la división de entrenamiento de los pasos 3 y 4.
- **B:** entrenado con todos los demás días.

Hay 8 días de ensayos.

| Modelo | A: división | B: todo |
|---|---|---|
| Nivel (error a 60 s) | 2,47 % | **2,31 %** |
| Temperatura (simulación libre) | 1,39 °C | 1,41 °C |

Estructuras alternativas de temperatura, entrenando con todo:
- pérdidas hacia una temperatura ambiente propia: 1,39 °C;
- calentador de potencia constante: 2,85 °C, falla cuando el estanque se calienta.

En temperatura, las constantes cambian mucho según qué días entren (Th 52–58, h0 35–55, retardo 30–45 s, ka 1,0–2,4). El límite es la variación de la planta entre días: **~1,4 °C en un día nuevo**.

Por eso los pasos 3 y 4 entrenan ahora con **todos** los ensayos (`usar_todo = true`; temperatura sin E06B). La validación honesta es la del paso 4b; los errores "de validación" que imprimen los pasos 3 y 4 ya son sobre datos de entrenamiento.

Modelos finales:
- **Nivel:** c4 0,0095; kq 0,501.
- **Temperatura:** Tc 16,5 °C; Th 54 °C; h0 45 %; retardo 40 s; ka 1,80. La curva de FV_03 no calienta bajo 11 %, la meseta entre 14 y 16 % vale 9,0 y llega a 16,9 en 25–30 %.

Los modelos entrenados con la división quedaron en `Modelos/versiones/2026-10-31_division/` (y su sintonía en `Datos/sintonia_division.mat`).

## Sintonía de los FLC (paso 10, 31-10-2026)

`Scripts/paso10_sintonia.m` ajusta las ganancias de la rutina CI sobre la planta reentrenada, en este orden:
- flujo: `Ku_f`, `Kde_f`;
- nivel: `Ku_n`, `Kde_n`;
- temperatura: `Ku_t`, `Kde_t` y `Ku_c`.

`Ke` se deja fijo, porque define el rango de error que el FLC normaliza a ±1.

Criterio:
- IAE con castigo por sobrepaso (sobre 5 % en flujo, 3 % en nivel y 0,3 °C en temperatura);
- oscilación (sobre 0,2 °C pico a pico);
- aumento del recorrido de la válvula.

Búsqueda: grilla y luego Nelder-Mead. La temperatura se evalúa a la vez con el modelo actual y con el del avance 3. Parte de los ajustes del avance 3 más el desacoplador estático con la tabla del modelo y `umin_t = 10`. Guarda `Datos/sintonia.mat` y `08_Resultados/sintonia_{flujo,nivel,temperatura}.png`.

| Tag | L5X | Sintonizado |
|---|---|---|
Valores finales, sobre el modelo entrenado con todos los datos:

| Tag | L5X | Sintonizado |
|---|---|---|
| `Ke_f` / `Kde_f` / `Ku_f` | 0,05 / 0,0134 / 34,4 | 0,05 / **0,0153** / **23,5** |
| `Ke_n` / `Kde_n` / `Ku_n` | 0,035 / 1,75 / 0,5 | 0,035 / **1,2** / **1,06** |
| `Ke_t` / `Kde_t` / `Ku_t` | 0,07 / 5 / 0,11 | 0,07 / **6,2** / **0,056** |
| `nbde_t` | 0,02 | **0,005** |
| `Ku_c` (desacoplador difuso) | 0,375 | **0,034** |
| `sw_ff_n` / `sw_ff_t` | 0 / 0 | **1 / 1** |
| `s_t` (desacoplador estático) | [10,6 16,35 37,08] | **[11,6 13,8 21,7]** |
| `umin_t` | 0 | **10** |

`s_n` queda igual: coincide con el modelo entre FT 0 y 70.

Resultados en la planta final, comparando L5X → ajustada (avance 3) → sintonizada:
- **Flujo:** sobrepaso máximo 7,7 → 4,5 %; el IAE casi no cambia porque lo limita la velocidad de la válvula (`dumax_f`).
- **Nivel:** IAE 2482 → 1826 → 1242.
- **Temperatura:** IAE 4175 → 2361 → 1818; sobrepaso 1,3 → 1,0 → 0,3 °C; oscilación final 2,3 → 1,3 → 0,2 °C.

Con el doble de ruido la sintonía sigue siendo mejor que la del avance 3. En nivel, la válvula se mueve algo más por el ruido (desviación en reposo 0,28 % contra 0,20 %). Con los valores redondeados de la tabla se obtiene el mismo resultado.

**Compromiso en temperatura:** en las versiones antiguas del modelo (13/10 y 14/10), esta sintonía es más lenta que la del avance 3 (IAE 1783–1855 contra 1509–1604), aunque sin sobrepaso. La primera sintonía, hecha con la división de datos, era algo más rápida (`Ku_t` 0,078, `Kde_t` 5,8, `Ku_c` 0,05).

## Paso 11: supervisor de flujo para la temperatura (02/11)

Las pruebas `T50_21oct_flujo_bajo` y `prueba11_2` mostraron que FV_03 mueve la temperatura solo ~2 °C entre el mínimo del calefont (~14 %) y ~22 %, y que bajar el flujo de 85 a 33 la sube ~7 °C (en estacionario entra tanta agua fría como sale).

`Scripts/paso11_supervisor_flujo.m` prueba la estrategia MIMO:
- FV_03 limitada a 14–22 % hace el ajuste fino;
- la rutina `SUP_FT` (agregada a `simular_plc`, se activa con `sw_sup = 1`) mueve la consigna de flujo cuando FV_03 se queda sin margen, dentro de `ft_min`–`ft_max` (20–85). Es un Sugeno de orden cero con 7 reglas sobre la posición de FV_03 y el error de temperatura; `Ke_sup = 0,5`, `Ku_sup = 2/60` (hasta 2 unidades de flujo por minuto).

Prueba: flujo del operador ~44, consigna de temperatura 30 → 36 → 26 → 30 °C. Error medio al final de cada escalón:

| Configuración | Tc 16,5: 36 / 26 °C | Tc 18,5: 36 / 26 °C |
|---|---|---|
| paso 10 (FV_03 10–100 %) | 2,26 / −0,08 | 1,18 / −0,02 |
| FV_03 14–22 % sin supervisor | 4,86 / −0,70 | 3,64 / −2,16 |
| FV_03 14–22 % + supervisor | **0,07 / 0,03** | **0,04 / 0,12** |

El paso 10 llega a 26 °C solo bajando FV_03 a ~12–13 %, donde el calefont real se apaga; y para 36 °C abre FV_03 hasta ~89 %, de donde tarda ~25 min en volver. Con supervisor, el flujo baja a 20 para 36 °C y sube a 55 (68 con Tc 18,5) para 26 °C; el sobrepaso es ~0,8 °C. Guarda `Datos/supervisor_flujo.mat` y `08_Resultados/supervisor_flujo_Tc{165,185}.png`.

## Presentación del avance 3

`Presentacion Avance 3.pptx` (raíz del proyecto) se armó sobre `Presentacion Avance 2.pptx`: mismo fondo, fuente y estilo de títulos, con el guion en las notas del orador (unos 5 min). Tiene 9 láminas: la 7 muestra el RMSE y el error cuadrado del paso 9, y la 8 el sistema de control actualizado.

El diagrama de la lámina 8 está en `Diagramas/sistema_control_avance3.tex` (TikZ, misma notación que el avance 2; en azul lo agregado o ajustado). Se compila con `pdflatex` (MiKTeX) y la imagen se saca con `pdftoppm -png -r 200 -singlefile sistema_control_avance3.pdf av3_sistema_control`, que va a `08_Resultados/avance3/`. Sus figuras salen de `Scripts/figuras_avance3.m`, que no entrena nada: usa los modelos guardados y `Datos/simulacion_flc.mat` (paso 8), deja las imágenes en `08_Resultados/avance3/` e imprime los números citados en las láminas. Si se reentrena un modelo o se cambia la simulación, hay que volver a correr el paso 8 y este script, y actualizar los números de las láminas.
