# Control difuso (FLC) y ANFIS de una planta térmica MIMO

Diseño e implementación de un **controlador difuso multivariable (MIMO)** para una planta
piloto de **temperatura y nivel**, con lazos SISO desacoplados de flujo. Incluye la
identificación de la planta a partir de **datos reales de ensayos**, el entrenamiento de
modelos **ANFIS** (redes neuro-difusas), la simulación en **MATLAB/Simulink** y la bajada a
**PLC + HMI**. Incorpora además un módulo de **robótica** (cinemática de manipuladores).

Proyecto del ramo **Tópicos en Control Automático** — Ingeniería Civil Electrónica,
Universidad de Concepción.

## Contenido

| Carpeta | Descripción |
|---|---|
| `00_Aprender_Fuzzy`, `02_Teoria_Fuzzy` | Material y apuntes de lógica difusa |
| `03_Planta_Termica` | Modelo Simulink de la planta térmica |
| `04_Diseno_Fuzzy` | Diseño del controlador difuso (reglas, funciones de pertenencia) |
| `06_Simulacion_y_ANFIS` | Scripts de identificación y simulación + modelos ANFIS entrenados (`.fis`, `.mat`) |
| `07_PLC_y_HMI` | Programa de PLC y pantallas de operación |
| `08_Resultados` | Figuras de modelado, entrenamiento y simulación |
| `Robótica` | Cinemática directa/inversa de manipuladores (parámetros Denavit-Hartenberg) |
| `MainProgram_Program (1).L5X` | Lógica de control exportada del PLC |

## Flujo de trabajo (resumen)

1. Importación y limpieza de datos de ensayos de la planta.
2. Identificación de modelos de flujo, nivel y temperatura.
3. Entrenamiento de controladores **ANFIS** y diseño de los lazos difusos (FLC).
4. Feedforward y desacoplador para la interacción entre variables.
5. Simulación en Simulink y validación.
6. Implementación en PLC con HMI.

## Herramientas

MATLAB · Simulink · Fuzzy Logic Toolbox (FLC/ANFIS) · PLC (Studio 5000 / L5X) · HMI.

## Autor

**Matías Varela Villena** — Ingeniería Civil Electrónica, Universidad de Concepción.
