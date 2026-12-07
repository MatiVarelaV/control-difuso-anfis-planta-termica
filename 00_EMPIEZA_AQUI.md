# Laboratorio de Tópicos en Control Automático

Grupo 5 · Planta 1: térmica · Organización del 23 de septiembre de 2026

**Tu tarea inmediata es diseñar una estrategia de control difuso y poder explicar cada decisión.** El archivo de Simulink describe la planta. El PDF `FLC.pdf` propone un controlador, pero todavía no hay un controlador implementado en los archivos disponibles.

## Por dónde empezar

1. Empieza por [Cómo funciona tu planta](00_Aprender_Fuzzy/00_Como_funciona_la_planta.md), reconstruida con tus dos carpetas de Laboratorio de Control. Luego lee [Fuzzy desde cero](00_Aprender_Fuzzy/01_Fuzzy_desde_cero.md). Avanza desde temperatura deseada, medición y error hasta convertir reglas en un número.
2. Sigue [Cómo diseñar el controlador de tu planta](00_Aprender_Fuzzy/02_Diseno_de_tu_planta.md). Conecta lo aprendido con tus válvulas, el modelo y el diseño multivariable.
3. Resuelve [los ejercicios](00_Aprender_Fuzzy/03_Ejercicios.md) antes de mirar las respuestas.
4. Consulta `FLC.pdf` después de esos pasos. Ahora podrás distinguir sus decisiones de diseño de los requisitos del profesor.

No necesitas comenzar leyendo todos los PDFs ni entendiendo OPC, PLC o ANFIS. Primero debes poder explicar un lazo de temperatura y hacer a mano un ejemplo de inferencia.

## Dónde está cada cosa

| Carpeta | Contenido y uso |
|---|---|
| `00_Aprender_Fuzzy` | Guías nuevas para aprender y tomar decisiones de diseño. |
| `01_Instrucciones` | Enunciado, syllabus y lista de grupos. Fuente de los requisitos. |
| `02_Teoria_Fuzzy` | Capítulos del curso, apuntes adicionales y fotos de clase ordenadas por tema. |
| `03_Planta_Termica` | Modelo Simulink original, diagnóstico y artículo de referencia. |
| `04_Diseno_Fuzzy` | Borrador `FLC.pdf` y capturas de propuestas alternativas. |
| `05_Entregas` | Qué corresponde a cada hito y qué debes poder justificar en el primero. |
| `06_Simulacion_y_ANFIS` | Lugar para futuras copias de trabajo, FIS, scripts y datos. |
| `07_PLC_y_HMI` | Lugar para la implementación posterior. |
| `08_Resultados` | Lugar para curvas, tablas y videos de pruebas ejecutadas. |
| `99_Organizacion` | Inventario de los 38 originales, huellas SHA256 y restauración opcional de sus ubicaciones. |

## Qué significa «hacer el diseño»

Decidir qué vas a controlar, qué vas a medir, qué actuadores usarás, qué señales entran al fuzzy, cómo defines sus etiquetas, cuáles son las reglas y cómo transformas la salida en mandos. Además, debes explicar el modelo y cómo coordinarás las variables que se afectan entre sí.

El enunciado pide para el **24/09** filosofía de solución, reglas, motor de inferencia, funciones de fusificación, desfusificación y modelo del proceso. Lo llama «Presentación Borrador estrategia» y le asigna 1 punto. No fija duración ni número de diapositivas. La guía de esta carpeta es para aprender, no es un guion de exposición.

## Estado real del material

- El grupo 5 corresponde a planta 1 por la regla de grupos impares del enunciado.
- `plantatermicav1.slx` contiene la planta y bloques OPC UA. No contiene un FIS ni un bloque controlador fuzzy.
- `FLC.pdf` es un borrador previo de diseño. Sus cinco etiquetas, 25 reglas y escalas son propuestas; no son exigencias explícitas del enunciado disponible.
- Las capturas contienen alternativas. No se deben ensamblar todas sin revisar sus diferencias.
- Las carpetas de laboratorio anterior se consultaron sin reorganizarlas. Confirmaron la recirculación caliente y la chaqueta de enfriamiento. La guía explica sus diferencias con la simplificación del SLX actual.
- No se ejecutó una simulación de la planta durante esta organización. Las guías distinguen ejemplos didácticos, cálculos del borrador y resultados que todavía hay que obtener.

Se conservaron los nombres y el contenido de todos los originales. Las nuevas guías no sustituyen las instrucciones del curso.
