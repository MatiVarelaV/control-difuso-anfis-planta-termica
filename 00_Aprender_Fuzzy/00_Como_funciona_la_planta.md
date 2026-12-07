# Primero: cómo funciona tu planta térmica

Esta explicación reúne los materiales de las dos carpetas que indicaste:

- `Control/Juan Pablo Segovia/Laboratorio de Control`.
- `2026-1/Lab de Control`.

El esquema de Planta 1 del laboratorio batch 2026-1 reaparece en el proyecto fuzzy 2026-2. Puedes reutilizar lo aprendido sobre el proceso y sus señales. El nuevo trabajo cambia la estrategia que calcula los mandos.

## 1. El estanque es el centro

Piensa en un recipiente con agua. Tiene un agitador M-01, que ayuda a mezclarla y a uniformar su temperatura. Hay tres cosas distintas que te interesa conocer:

- **Nivel:** cuánto líquido hay dentro, medido como altura o porcentaje calibrado por LT-01.
- **Temperatura:** qué tan caliente está, medida por TT-01.
- **Caudal de descarga:** cuánto líquido sale por unidad de tiempo, representado por FT-01 en el esquema.

La temperatura no es la cantidad de calor almacenada. Dos estanques a igual temperatura pueden contener distinta energía si tienen diferente cantidad de agua. Más agua suele requerir más energía para lograr el mismo aumento de temperatura.

## 2. La alimentación agrega agua

El agua de alimentación entra por FV-01. Si entra más de la que sale, el nivel aumenta. Si está más fría que el contenido, también tiende a reducir su temperatura al mezclarse.

Por eso abrir una válvula para corregir el nivel puede perturbar la temperatura.

## 3. La descarga retira agua

La bomba B-01 y la línea con FV-02 permiten la descarga. FT-01 representa su medición de caudal. Los apuntes describen una placa orificio y presión diferencial para obtener esa medición.

Si aumenta la descarga y la alimentación se mantiene, el nivel tiende a bajar. El controlador de flujo puede regular esa descarga, mientras la coordinación de nivel compensa el cambio por la alimentación.

## 4. El circuito caliente recircula agua

La bomba B-02 extrae agua del propio estanque, la impulsa por un calentador alimentado por gas y la devuelve. FV-03 regula el paso en ese circuito, según el P&ID detallado y el preinforme de Lab 4.

El agua retornada aporta energía cuando llega más caliente que la que salió. La relación básica es:

```
calor neto aportado por recirculación
    = caudal másico recirculado × calor específico × (T_retorno − T_estanque)
```

Pero es agua que salió y volvió. **La recirculación no agrega volumen neto al estanque**, si desprecias acumulación en tuberías. No la confundas con una segunda alimentación externa.

Abrir más FV-03 puede cambiar el caudal recirculado y el intercambio térmico. La relación cuantitativa entre apertura y calor depende del calentador y del punto de operación. El signo positivo y la ganancia constante que usa Simulink son parte de su aproximación, no una ley universal de un calefont.

## 5. La chaqueta enfría sin mezclar sus aguas

La chaqueta es un espacio que rodea el estanque. Por ella circula agua de refrigeración, regulada por FV-04. El agua del estanque y el agua de refrigeración permanecen separadas por una pared.

El calor pasa del contenido más caliente a la chaqueta más fría. En condiciones normales de enfriamiento, aumentar su caudal puede mantenerla más fría y favorecer la extracción de calor. El enfriamiento depende de temperaturas, caudal e intercambio a través de la pared.

Por eso **el caudal de la chaqueta no entra en el balance de volumen del estanque**.

```mermaid
flowchart LR
    A[Agua de alimentación] --> V1[FV-01]
    V1 --> E[Estanque con agitador]
    E --> B1[B-01 y descarga]
    B1 --> V2[FV-02 y medición FT-01]
    V2 --> S[Salida del proceso]
    E --> B2[B-02]
    B2 --> C[Calentador a gas]
    C --> V3[FV-03]
    V3 --> E
    R[Agua de refrigeración] --> V4[FV-04]
    V4 --> J[Chaqueta]
    J --> D[Salida de refrigeración]
    E -. Transferencia de calor .-> J
```

Las flechas continuas indican recorrido del agua. La conexión punteada indica transferencia de calor, sin mezcla de líquidos.

## 6. Lo que controlaban antes y lo que propones ahora

| Parte | Laboratorio batch anterior | Propuesta de `FLC.pdf` |
|---|---|---|
| Nivel | Lazo LIC con trayectoria de referencia. | FLC de nivel coordinado con temperatura. |
| Temperatura | TIC actúa sobre FV-03 en el esquema y el programa consultado. | FLC térmico produce una demanda que se reparte entre FV-03 y FV-04. |
| Refrigeración | HC/manual o ajustes de secuencia sobre FV-04. | Actuador de enfriamiento dentro del repartidor propuesto. |
| Flujo | FIC sobre FV-02. | FLC de flujo con su propio objetivo. |
| Algoritmo | El enunciado de Lab 4 pide PID. | El nuevo enunciado pide controladores difusos. |

«Manual» en el esquema anterior significa que ese mando no cerraba automáticamente el lazo de temperatura. No demuestra que la válvula carezca de accionamiento eléctrico: los planos de salidas y el programa contienen FV-04.

La tabla compara versiones de estrategia. No afirma que el diseño fuzzy ya esté implementado.

## 7. El modelo físico y el Simulink actual son distintos

Para el volumen de agua del estanque, con recirculación ideal:

```
dV/dt = caudal de alimentación − caudal de descarga
```

El balance conceptual de energía, con mezcla uniforme, puede escribirse como:

```
ρ·cp·V·dT/dt
  = ρ·cp·q_alimentación·(T_alimentación − T)
  + ρ·cp·q_recirculación·(T_retorno − T)
  − calor hacia la chaqueta
  − pérdidas al ambiente
```

Aquí q es caudal volumétrico, ρ densidad y cp calor específico. La descarga de líquido a la misma temperatura del estanque queda incorporada al usar el balance de masa: no se vuelve a añadir arbitrariamente un término independiente que enfriaría por sí solo el líquido restante. El volumen sí cambia la rapidez térmica y puede generar acoplamientos.

En cambio, el SLX disponible emplea:

```
balance de nivel = 1,433·Qe + u3 − Qs
entrada térmica = u3 − 0,2·u4 − 0,4·u1
dinámica térmica = 2 / (80s + 1)
```

El término **+u3 en el nivel** representa una entrada nueva. Esa simplificación ya está declarada en `FLC.pdf`. Debes decidir con el alcance del curso si diseñas contra ese modelo didáctico o si se exige ajustar su balance a la recirculación real. La organización realizada no cambia el SLX.

Los dos archivos llamados `plantatermicav1.slx`, uno en 2026-1 y otro en Tópicos, tienen contenido diferente. Tampoco conviene copiar parámetros entre ellos solo por compartir nombre.

## 8. Qué aportaron las dos carpetas y qué no debes trasladar automáticamente

| Fuente consultada | Aporte | Precaución de interpretación |
|---|---|---|
| Lab 4, `Laboratorio N°4 2026-1.pdf`, p. 1 | Esquema oficial de Planta 1, circuitos y estrategia PID batch. | Es la tarea anterior, no la rúbrica fuzzy. |
| `Pre_informe_4_Control_MV_2026.pdf`, páginas PDF 7–10 | Fotografías y descripción de FV-01...04, calentamiento y refrigeración. | Es un preinforme de estudiantes, no una calibración certificada. |
| `Resumen_LucasAcevedo.pdf`, p. 4 | P&ID detallado que muestra retorno caliente al mismo estanque, B-02 y chaqueta. | Es un resumen. Su p. 3 tiene una etiqueta de descarga inconsistente. |
| `Guia_Control/secciones/02_modelacion_fenomenologica.tex` | Explica recirculación, balances de masa y energía. | Propone controlar con FV-04 en una sección; el esquema anterior usa FV-03 como TIC. |
| `Planta/Varela.L5X` | El programa consultado calcula el mando térmico sobre FV_03 y usa FV_04 en la secuencia. | Evidencia de una versión de programa, no de su ejecución actual. |
| `Manual_Tecnico_Planta1_LabControl.pdf` | Compilación sobre componentes y PLC. | Tiene descripciones de FV-03/chaqueta que discrepan con las fuentes anteriores. |
| `Modelación Fenomenologica Reactor P1.pdf` | Ejemplo teórico de balances en un reactor. | Incluye reacción química, vapor y parámetros en unidades inglesas. No demuestra que esos fenómenos o parámetros correspondan a tu equipo con agua. |

Para entender el fuzzy, conserva esta imagen: **mides cómo está el estanque y eliges cuánto alimentar, descargar, calentar y enfriar**. Las reglas difusas serán una forma explícita de tomar esas decisiones.

Siguiente lectura: [Fuzzy desde cero](01_Fuzzy_desde_cero.md).
