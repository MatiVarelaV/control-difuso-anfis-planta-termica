# Preparación de la interrogación oral (Proyecto 1)

Hay dos documentos:

- `Respuestas_interrogacion_Proyecto1.pdf` responde las 11 preguntas reales de la interrogación (el documento del profesor está en la raíz: `Interrogación Oral Tópicos en Control Proyecto N°!.pdf`). Cada respuesta termina con un recuadro que dice en qué sección y página de la guía, del apunte integral (`output/pdf/Apunte_integral_ANFIS.pdf`) o del material del curso se puede estudiar más.
- `Guia_interrogacion_Proyecto1.pdf` reúne las preguntas probables en seis bloques: fundamentos, inferencia, sintonía, MIMO, ANFIS y PLC. Cada pregunta trae la teoría paso a paso, ejemplos resueltos, cómo se aplicó en la planta y una respuesta corta para la pizarra. No incluye robótica (Proyecto 2).

Desde el 04/11 los números del proyecto son los del L5X cargado en la planta el 03/11 (`07_PLC_y_HMI/3-11_V3.L5X`): ganancias, períodos (0,1 / 1 / 2 s), desacopladores y el MFLC temperatura–flujo (sección 4.6 de la guía). Los de la simulación del 31/10 quedan como antecedente en las tablas. En las respuestas, `\Gref` suma 7 a la página impresa, porque el índice de la guía ocupa dos páginas. Si cambian los parámetros del PLC, hay que actualizar los bloques 2, 3, 4 y 7 de la guía y las preguntas 1, 2, 3 y 11.

## Cómo recompilar

Desde `fuente/`, con MiKTeX, dos pasadas de cada uno:

```
pdflatex guia_interrogacion.tex
pdflatex respuestas_interrogacion.tex
```

- `respuestas_interrogacion.tex` es el archivo principal de las respuestas; cada pregunta está en `respuestas/r01_pid.tex` a `respuestas/r11_tiempo_muerto.tex`.
- `datos/sup3.dat` y `datos/sup5.dat` son las superficies de control de la guía, calculadas con la misma lógica que las rutinas del PLC.
- `datos/tiempo_muerto.dat` es la simulación de la pregunta 11: el FLC de 5 etiquetas sobre una planta con L/τ = 2, con tres sintonías y con predictor de Smith.
- `figuras/` tiene copias de cuatro gráficos de `08_Resultados`.

Las referencias de las respuestas a la guía y al apunte integral usan páginas impresas, escritas a mano en los capítulos de `respuestas/`. Si se modifica la guía y cambian sus páginas, hay que revisar esas referencias. Los enlaces abren los otros PDF con rutas relativas a esta carpeta (funcionan en Adobe Acrobat).
