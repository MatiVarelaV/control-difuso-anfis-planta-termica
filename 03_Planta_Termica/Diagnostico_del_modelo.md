# Diagnóstico de plantatermicav1.slx

Revisión del 23-09-2026. Inspección estática del contenedor ZIP/XML, de bibliotecas locales de MATLAB y del texto de `FLC.pdf` (borrador del 22-09-2026); no se abrió ni simuló la planta, no se conectó a OPC UA y no se modificó el original.

## Qué significa para alguien que está empezando

Tienes dos piezas distintas que se complementan. `plantatermicav1.slx` representa cómo responde la planta cuando se mueven las válvulas. `FLC.pdf` explica un controlador propuesto que decidirá cómo moverlas. Que el servidor OPC se llame `FLC` no quiere decir que el control ya esté implementado dentro del SLX.

El borrador propone conservar tres bloques fuzzy: uno de nivel, uno de temperatura y uno de flujo. Nivel y temperatura se coordinan porque una misma válvula puede afectar ambas variables; a esto se refiere el MIMO estructurado con anticipación (FF). El flujo tiene su propia consigna y controla FV-02. No hace falta reemplazar esta estructura para organizar la primera exposición.

En lenguaje cotidiano: el error indica cuánto falta para llegar al valor deseado; la derivada filtrada indica si esa diferencia crece o disminuye; las reglas deciden aumentar, mantener o disminuir la acción. La salida del fuzzy es un incremento que se acumula, de modo que al llegar al objetivo no se cierre automáticamente una válvula que necesita permanecer parcialmente abierta.

Las páginas 8–9 de `FLC.pdf` coinciden con la estructura y los coeficientes encontrados en el SLX actual. Su lista de fuentes menciona una versión `plantatermica.slx`; conviene actualizar en la presentación el nombre y versión realmente usados. Los archivos LaTeX, MATLAB y figuras mencionados en la última página del PDF no quedan demostrados por esa mención: hay que ubicarlos o declarar que solo se dispone del PDF.

## Comprobado en el archivo

- Modelo guardado con MATLAB/Simulink R2026a; última modificación registrada 22-09-2026; versión interna 27.10.
- Solver `ode45`; tiempo final `inf`; `ReturnWorkspaceOutputs=off`. No es una demostración autónoma preparada para terminar y entregar gráficas.
- No existe ningún bloque Fuzzy Logic Controller, FIS embebido ni realimentación de control en este SLX. Es el modelo de la planta y su comunicación.
- Cuatro bloques `OPC UA Read` leen `FV_01`, `FV_02`, `FV_03`, `FV_04` desde el servidor seleccionado `FLC`.
- Un bloque `OPC UA Write` publica, en ese orden, `LT_01`, `FT_01`, `TT_01` en `FLC`.
- El SLX contiene referencias a las bibliotecas `simulink`, `simulink_extras` y `opcualib`. No aparecen callbacks de inicialización ni scripts de usuario referenciados en `blockdiagram.xml`.
- MATLAB R2026a está instalado. Existen físicamente Fuzzy Logic Toolbox e Industrial Communication Toolbox R2026a, y `opcualib.slx`. No se verificó licencia en ejecución ni conectividad con el servidor.

## Señales y estructura exacta

Definir `u1=FV_01`, `u2=FV_02`, `u3=FV_03`, `u4=FV_04`. Las unidades físicas y la correspondencia física de cada válvula no están declaradas en el modelo: no afirmar que una válvula es vapor o agua fría sin contrastar el enunciado/P&ID.

| Señal | Tratamiento comprobado |
|---|---|
| FV_01 | Saturación 0..100 antes de MODELO FV_01; salida Qe. Además, su señal **antes de saturar** se multiplica por -0.4 en la rama térmica. |
| FV_02 | Saturación 0..100 antes de MODELO FV_02; salida Qs. |
| FV_03 | Entra positivamente en el balance del estanque y en la rama térmica, sin saturación local de entrada. |
| FV_04 | Entra con ganancia -0.2 a la rama térmica, sin saturación local de entrada. |
| LT_01 | Balance → integrador → retardo → ruido → saturación 0..105. |
| FT_01 | Qs → ruido → saturación 0..100. |
| TT_01 | Dinámica térmica → retardo → ruido → saturación 0..1000. |

### Rama térmica

La entrada del bloque térmico es exactamente:

`v(t) = u3(t) - 0.2*u4(t) - 0.4*u1(t)`.

El bloque `Transfer Fcn (with initial outputs)` tiene numerador `[2]`, denominador `[80 1]`, salida inicial solicitada `Y0=18`, entrada inicial `U0=0`. Después hay un retardo de `0.2`, ruido y saturación de medición `[0,1000]`.

Para variaciones de entrada, antes del ruido/saturación:

`G_T(s) = 2*exp(-0.2*s)/(80*s+1)` desde v hacia TT.

Equivalente dinámico antes del retardo: `80*dT/dt + T = 2*v`, con la inicialización del bloque. `Y0=18` es una condición inicial solicitada; **no** hay un sesgo constante +18 ni una temperatura ambiente sumada en el diagrama. La biblioteca local confirma que la máscara convierte la transferencia a espacio de estados y obtiene estados iniciales mediante `getxo`. No conviene reemplazar sin comprobar por `18 + G*u`.

Signos derivados del diagrama: aumentar FV_03 tiende a subir TT; aumentar FV_04 o FV_01 tiende a bajarla. FV_02 no tiene camino directo a TT en este modelo.

### Rama de nivel

`balance(t) = 1.433*Qe(t) + u3(t) - Qs(t)`.

El bloque `FdT Estanque` tiene denominador `[96.211 0]` y numerador estándar no sobreescrito (1): `1/(96.211*s)`. Sigue un retardo de `0.2`, ruido y saturación `[0,105]` antes de LT_01.

La saturación está en la medición, no dentro del integrador: un balance distinto de cero puede seguir acumulando estado aunque LT_01 ya aparezca recortado. Es relevante al elegir un punto de operación.

### Rama de caudal y modelos FV_01/FV_02

Ambos subsistemas tienen la misma estructura y parámetros. Entrada: posición de válvula ya recortada a `[0,100]`. Salida: Qe para FV_01 y Qs para FV_02. Tres transferencias de primer orden corren en paralelo sobre la misma entrada. A cada salida se suma un sesgo y luego se aplica un retardo. Un Multiport Switch selecciona la rama según la **posición actual** de la válvula:

| Posición actual | Ganancia K | Constante tau | Sesgo b | Retardo L |
|---|---:|---:|---:|---:|
| 0 <= u < 30 | 2.2843 | 0.2375 | 8.5 | 0.4484 |
| 30 <= u < 70 | 0.56989 | 0.2669 | 52 | 0.5232 |
| 70 <= u <= 100 | 0.18732 | 0.287 | 76 | 0.484 |

En cada rama: `x_i(s)=K_i/(tau_i*s+1)*u(s)` y se retrasa `x_i(t)+b_i`. Fuera de los intervalos el selector tiene puerto adicional de valor 0, aunque las saturaciones previas mantienen la entrada dentro del intervalo normal. No son tres modelos independientes que se reinicien en cada cambio de tramo.

En régimen permanente, Q(u) por tramo es `2.2843*u+8.5`, `0.56989*u+52` o `0.18732*u+76`. Hay cambios entre las rectas al cruzar 30 y 70; a u=0 el sesgo de la primera rama es 8.5. No asumir cierre hermético (Q=0) en esta representación.

FT_01 se obtiene de Qs (salida del modelo FV_02), con ruido y saturación `[0,100]`.

### Ruido

Son tres bloques Band-Limited White Noise. Parámetros guardados (el campo interno `Cov` representa el parámetro del bloque; no reportarlo sin más como desviación estándar):

| Salida | Cov | Ts | Seed |
|---|---:|---:|---:|
| LT_01 | 0.8 | 0.1 | 33331 |
| FT_01 | 0.2 | 0.1 | 23341 |
| TT_01 | 0.01 | 0.1 | 23341 |

## Dependencias y asuntos pendientes

- Hace falta el servidor OPC UA denominado `FLC`, su endpoint/configuración, los siete nodos y un cliente/controlador que escriba FV_01..04 y lea las mediciones. El SLX solo conserva selección y listas de nodos; esta revisión no acreditó servidor operativo.
- El nombre `FLC` no demuestra que exista un fuzzy implementado: es el nombre del servidor seleccionado.
- No se encontraron archivos `.m` o `.fis` al inicio de esta inspección; la existencia de un controlador en otra plataforma debe comprobarse en los demás archivos.
- Los requisitos y el P&ID sí están entre los PDF del proyecto y se revisan en el informe general; esta inspección técnica aislada no los había evaluado directamente. El borrador `FLC.pdf` aporta contexto y asignación física: FV-01 alimentación fría, FV-02 descarga, FV-03 circuito caliente, FV-04 chaqueta. Los rangos certificados de sensores y unidades geométricas no se deducen de las saturaciones del SLX.

## Compatibilidad con FLC.pdf y recirculación

El borrador es un diseño previo que debe aprovecharse, no sustituirse por un controlador de temperatura aislado. Propone Mamdani tipo 1, AND e implicación mínimo, agregación máximo y centroide; cinco etiquetas por antecedente, 25 reglas por bloque y tres bloques. Las escalas y períodos son propuestas iniciales, no sintonías validadas. Ninguno de esos motores está incorporado en este SLX.

Su coordinación térmica parte de `w=0.4*u1+bT`, recorta w a `[-20,100]` y reparte `u3=max(w,0)`, `u4=max(-w/0.2,0)`. Esto coincide con los signos y coeficientes de la rama térmica. La compensación de nivel usa el caudal descargado y el caliente estimado para elegir una alimentación fría, con inversión de una rama monótona calibrada. Esa restricción es pertinente: las rectas de las válvulas cambian en 30 y 70.

El P&ID, según el borrador, contiene una recirculación caliente. En una recirculación ideal, el flujo sale y retorna al mismo volumen: su contribución neta al balance de masa es cero (`dV/dt=q_frio-q_descarga`). La energía transportada por el retorno sí modifica temperatura. El SLX modela en cambio FV-03 como aporte nuevo al nivel (`dV/dt=q_frio+q_caliente-q_descarga`). El borrador declara expresamente esta simplificación; hay que explicarla en la exposición y mantener pendiente su equivalencia física. Omitir solamente el retardo de recirculación no justifica transformar un retorno en aporte nuevo.

Incluso en la simplificación, las consignas deben ser alcanzables simultáneamente: si el aporte caliente supera la descarga disponible, cerrar alimentación fría no basta para impedir que suba el nivel. El propio borrador reconoce que hace falta limitar/coordinar esa demanda o declarar incompatibilidad. El controlador de flujo sigue usando FV-02 como autoridad exclusiva.

## Secuencia para aprenderlo desde cero, sin guion de exposición

1. **Entender las tres mediciones.** Nivel es cuánto líquido hay; temperatura es qué tan caliente está; flujo es cuánto circula por unidad de tiempo o su escala calibrada. Relacionar LT-01, TT-01 y FT-01 con esas ideas y ubicarlas en el P&ID. Resultado de aprendizaje: poder nombrarlas sin mirar apuntes.
2. **Entender las cuatro acciones.** Recorrer las válvulas del P&ID y comparar con sus caminos en el SLX. Aumentar una válvula no siempre produce una sola consecuencia: FV-01 afecta nivel y temperatura; FV-03 también en la simplificación. Resultado: escribir una tabla de qué sube o baja cuando cambia cada mando.
3. **Entender qué falta por programar.** La planta recibe mandos y devuelve mediciones; el controlador calculará mandos usando consignas y mediciones. OPC UA comunica esas señales. El servidor llamado FLC no reemplaza la lógica de control. Resultado: dibujar a mano la cadena consigna → controlador → válvulas → planta → sensores → controlador.
4. **Entender error y tendencia.** Si quiero 50 y mido 45, `e=5`: falta subir. Si el error era 8 y ahora es 5, se está acercando. Relacionar esto con la derivada filtrada. Resultado: resolver cuatro ejemplos con error positivo/negativo y tendencia creciente/decreciente.
5. **Entender fuzzy con un bloque.** Leer las cinco etiquetas del borrador, las membresías que se solapan y dos reglas de la matriz. Una entrada puede pertenecer parcialmente a más de una etiqueta. El min calcula fuerza de cada regla, el max une resultados y el centroide devuelve un número. Resultado: seguir el ejemplo `e_n=0.25`, `d_n=-0.125` del PDF hasta `z=0.09375`, explicando qué representa cada paso.
6. **Entender la acción incremental.** z no es directamente porcentaje de válvula. Se convierte en incremento y se suma al mando; con error y tendencia nulos se mantiene la apertura de equilibrio. Después actúan límites y seguimiento del mando aplicado. Resultado: hacer dos actualizaciones numéricas sencillas y una que alcance saturación.
7. **Volver al sistema completo.** Aplicar la misma lógica a nivel, temperatura y flujo; estudiar por qué nivel/temperatura necesitan coordinación y por qué FV-02 debe tener una autoridad única. Revisar el FF como compensación anticipada de una perturbación medida. Resultado: poder explicar cada flecha del esquema de `FLC.pdf` p.2.
8. **Estudiar el modelo con sentido físico.** Entender que un desbalance de caudal acumula nivel y que la temperatura responde lentamente. Distinguir recirculación física de aporte nuevo simulado. Resultado: justificar los signos de las dos ecuaciones sin memorizar coeficientes.

La validación dinámica viene después de comprender el diseño y según el hito del enunciado: preparar una copia autónoma de trabajo, sustituir interfaces OPC por entradas/salidas locales, fijar un punto de operación factible, integrar el controlador y registrar respuestas. Solo entonces informar sobreimpulso, IAE, tiempo de establecimiento y robustez; esos resultados no se deducen de una matriz de reglas o de una superficie fuzzy.

