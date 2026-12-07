% PASO 1 - Importar las tendencias de la planta y guardarlas en un solo .mat
%
% Lee todos los CSV de "Datos de la planta", une las tendencias que se
% grabaron en paralelo y deja todo en  ..\Datos\ensayos.mat  (variable E).
% Después, cada ensayo se usa así:
%     load ensayos.mat
%     e = E(nombres == "escalon flujo 5 en 5%,FV04=30");
%     plot(e.t, e.datos.FT_01)

clear; clc
aqui    = fileparts(mfilename('fullpath'));
carpeta = fullfile(aqui, '..', '..', 'Datos de la planta');
salida  = fullfile(aqui, '..', 'Datos', 'ensayos.mat');

archivos = dir(fullfile(carpeta, '*.CSV'));
for i = 1:numel(archivos)
    E(i) = importar_tendencia(fullfile(archivos(i).folder, archivos(i).name)); %#ok<SAGROW>
end
% Ensayos que llegaron como Excel. "nivel.xlsx" no se lee: es una copia de nivel_10_09.xlsx
for nm = ["flujo1" "nivel_10_09" "Temperatura"]
    E(end + 1) = importar_excel(fullfile(carpeta, nm + ".xlsx")); %#ok<SAGROW>
end
nombres = [E.nombre];

% Ensayos en lazo abierto con dos tendencias en paralelo: nivel/flujo + temperatura
E(end + 1) = unir_tendencias(E(nombres == "nivel_flujo_1_10_1"), E(nombres == "temperatura_1_10"), "abierto_1_10");
E(end + 1) = unir_tendencias(E(nombres == "nivel_flujo_7_10"),   E(nombres == "temperatura_7_10"), "abierto_7_10");
E(end + 1) = unir_tendencias(E(nombres == "nivel_flujo_29_09"),  E(nombres == "temperatura_29_09"), "abierto_29_09");
nombres = [E.nombre];

save(salida, 'E', 'nombres');

% Resumen
fprintf('%-58s %5s %8s  %s\n', 'Ensayo', 'Ts[s]', 'min', 'Tags');
for i = 1:numel(E)
    fprintf('%-58s %5.1f %8.1f  %s\n', E(i).nombre, E(i).Ts, E(i).t(end) / 60, ...
        strjoin(E(i).datos.Properties.VariableNames, ' '));
end
fprintf('\nGuardado en %s\n', salida);
