% PASO 8 - Simula los FLC del PLC sobre la planta identificada
%
% Lógica de control: las rutinas ST del archivo L5X traducidas una a una a
% MATLAB (en simular_plc.m, con el mismo nombre que en el PLC). Los
% parámetros NO están copiados a mano: se leen de la rutina CI del L5X, así
% que si cambian una sintonía en el PLC y vuelven a exportar, basta con
% ejecutar este script de nuevo. Si cambian la LÓGICA, hay que actualizar la
% traducción.
%
% Igual que en el PLC, el programa corre cada 100 ms; el FLC de flujo actúa
% cada 0,1 s, el de nivel cada 0,5 s y el de temperatura cada 1 s.
% No se simula SEGURIDAD (solo actúa con LT_01 > 105 % o con sw_parada).
%
% Planta: los modelos de los pasos 2 a 4, con FV_04 fija en 30 % y ruido de
% medición parecido al real.
%
% Tres pruebas, cada una partiendo en equilibrio y con todo en automático:
%   1) consigna de nivel 50 -> 65 -> 50 %
%   2) consigna de temperatura 25 -> 28 -> 25 °C
%   3) consigna de flujo 44 -> 70 -> 44 (perturba al nivel y a la temperatura)
% Cada prueba se corre con cada fila de "configs":
%   - el L5X tal como viene (CI deja apagados los FF y el ajuste por nivel g_t);
%   - sintonía ajustada: zona muerta de la derivada de temperatura nbde_t de 0,02
%     a 0,005 °C/s, desacoplador difuso nivel->temperatura Ku_c de 0,375 a 0,1 y
%     feedforward de nivel encendido;
%   - lo mismo más el desacoplador estático (FF_TT, que en el PLC se llama "FF de
%     temperatura") con la tabla s_t calculada del modelo.
% La lógica del PLC está en simular_plc.m y la lectura del CI en leer_ci.m.
% Ejecutar antes los pasos 1 a 5.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
archivo_l5x = fullfile(aqui, '..', '..', 'MainProgram_Program (1).L5X');
addpath(fullfile(aqui, '..', 'Modelos'));
cargar_modelos;                              % fis_flujo, ff (curvas), kq, c4, Tc, Th, h0, ka, ret_temp
FV04 = 30;

%% 1. Parámetros del PLC (rutina CI del L5X)
ci = leer_ci(archivo_l5x);
fprintf('Parámetros leídos de la rutina CI del L5X:\n');
fprintf('  flujo:       Ke %.4g  Kde %.4g  Ku %.4g  tau %.3g  periodo %d ms\n', ci.Ke_f, ci.Kde_f, ci.Ku_f, ci.tau_f, ci.Tm_HMI_f);
fprintf('  nivel:       Ke %.4g  Kde %.4g  Ku %.4g  filtro %.3g s  periodo %d ms\n', ci.Ke_n, ci.Kde_n, ci.Ku_n, ci.tau_filtro_n, ci.Tm_HMI);
fprintf('  temperatura: Ke %.4g  Kde %.4g  Ku %.4g  tau %.3g  periodo %d ms\n', ci.Ke_t, ci.Kde_t, ci.Ku_t, ci.tau_t, ci.Tm_HMI_t);
fprintf('  desacoplador difuso nivel->temperatura: Ku %.4g;  FF nivel s_n = [%s];  desacoplador estático s_t = [%s];  g_t = [%s]\n', ...
    ci.Ku_c, num2str(ci.s_n, '%.4g  '), num2str(ci.s_t, '%.4g  '), num2str(ci.sg_t, '%.4g  '));
fprintf('  en CI: sw_ff_n = %d, sw_ff_t = %d, sw_g_t = %d\n\n', ci.sw_ff_n, ci.sw_ff_t, ci.sw_g_t);

% Tablas del FF de nivel y del desacoplador estático que da el modelo (paso 5) en los mismos puntos de FT que usa el PLC
% (0, 50 y 100), para 25 °C y FV_04 = 30 %. En FT = 100 el FF de nivel se sale de
% la curva de FV_01 (el modelo de nivel es débil sobre 54 %).
FTp = [0 50 100];
sn_mod = interp1(ff.inv_g_q, ff.inv_g_u, min(kq * FTp * (1 + c4 * FV04), max(ff.inv_g_q)));
st_mod = interp1(ff.inv_qh_q, ff.inv_qh_u, min((kq * FTp + ka) * (25 - Tc) / (Th - 25), max(ff.inv_qh_q)));
fprintf('FF de nivel:       PLC s_n = [%s]   modelo = [%s]\n', num2str(ci.s_n, '%7.2f'), num2str(sn_mod, '%7.2f'));
fprintf('Desacoplador est.: PLC s_t = [%s]   modelo = [%s]\n\n', num2str(ci.s_t, '%7.2f'), num2str(st_mod, '%7.2f'));

%% 2. Pruebas
dt = 0.1;                                    % paso de la planta = ciclo del PLC [s]
ruido = struct('LT', 0.5, 'FT', 0.3, 'TT', 0.015);    % desviación estándar del ruido de cada sensor
pruebas = { 'nivel',       40, @(t) struct('SP_n', 50 + 15*(t >= 120 & t < 1200), 'SP_t', 25, 'dSP_f', 0)
            'temperatura', 50, @(t) struct('SP_n', 50, 'SP_t', 25 + 3*(t >= 120 & t < 1500), 'dSP_f', 0)
            'flujo',       40, @(t) struct('SP_n', 50, 'SP_t', 25, 'dSP_f', 26*(t >= 120 & t < 1200)) };
% Cada configuración cambia algunos parámetros del CI antes de partir. Para probar
% otra sintonía, agrega una fila, por ejemplo  'Ku_t a la mitad', struct('Ku_t', 0.055)
ajuste = struct('nbde_t', 0.005, 'Ku_c', 0.1, 'sw_ff_n', 1);
ajuste_ff = ajuste;  ajuste_ff.sw_ff_t = 1;  ajuste_ff.s_t = st_mod;
configs = {'L5X tal cual', struct()
           'ajustada (nbde_t, Ku_c, FF nivel)', ajuste
           'ajustada + desacoplador estático (s_t del modelo)', ajuste_ff};

R = struct();
for p = 1:size(pruebas, 1)
    for c = 1:size(configs, 1)
        R(p, c).sim = simular_plc(ci, configs{c, 2}, pruebas{p, 3}, pruebas{p, 2} * 60, dt, ruido, ...
                              fis_flujo, d_flujo, ff, kq, c4, Tc, Th, h0, ka, ret_temp, FV04);
    end
end

%% 3. Resultados
for p = 1:size(pruebas, 1)
    fprintf('==== Prueba de %s ====\n', pruebas{p, 1});
    fprintf('%-42s %8s %15s %8s %8s %15s %8s %10s %10s\n', 'configuración', 'LT desv', 'LT asent 1/2', 'LT osc', ...
        'TT desv', 'TT asent 1/2', 'TT osc', 'FV_01', 'FV_03');
    for c = 1:size(configs, 1)
        m = metricas(R(p, c).sim, pruebas{p, 1});
        R(p, c).m = m;
        fprintf('%-42s %7.2f%% %6.0f / %4.0f s %7.2f%% %7.2f°C %6.0f / %4.0f s %6.2f°C %4.1f-%4.1f %4.1f-%4.1f\n', configs{c, 1}, ...
            m.LT_desv, m.LT_asent1, m.LT_asent2, m.LT_oscil, m.TT_desv, m.TT_asent1, m.TT_asent2, m.TT_oscil, ...
            m.FV01_min, m.FV01_max, m.FV03_min, m.FV03_max);
    end
    fprintf('\n');
end
fprintf(['desv: en la variable cuya consigna cambia, el sobrepaso; en las demás, la mayor distancia a su consigna.\n' ...
         'asent 1/2: tiempo para quedar dentro de +-1 %% (nivel) o +-0,5 °C (temperatura) tras el 1er y el 2º cambio (Inf = no llega).\n' ...
         'osc: pico a pico en los últimos 5 min.  FV_01, FV_03: rango recorrido por la válvula.\n']);
save(fullfile(aqui, '..', 'Datos', 'simulacion_flc.mat'), 'R', 'pruebas', 'configs', 'ci');

%% 4. Figuras (una por prueba; un color por configuración)
colores = {[0 0 0], [0 0.35 0.9], [0 0.6 0.2]};
for p = 1:size(pruebas, 1)
    figure('Position', [40 40 1400 900]);
    tiledlayout(5, 1, 'TileSpacing', 'compact');
    r0 = R(p, 1).sim;  t = r0.t / 60;
    titulos = {'LT\_01 [%]', 'TT\_01 [°C]', 'FT\_01', 'FV\_01 [%]', 'FV\_03 [%]'};
    campos  = {'LT', 'TT', 'FT', 'FV01', 'FV03'};
    consig  = {'SP_n', 'SP_t', 'SP_f', '', ''};
    for v = 1:5
        nexttile; hold on; grid on; box on
        for c = 1:size(configs, 1)
            plot(t, R(p, c).sim.(campos{v}), 'Color', colores{c});
        end
        if ~isempty(consig{v}), plot(t, r0.(consig{v}), 'r--'); end
        ylabel(titulos{v});
        if v == 1
            legend([configs(:, 1); {'consigna'}], 'Location', 'best');
            title(sprintf('Prueba de %s: FLC del PLC sobre la planta identificada (FV\\_04 = %d %%)', pruebas{p, 1}, FV04));
        end
    end
    xlabel('min');
    exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', ['flc_prueba_' pruebas{p, 1} '.png']), 'Resolution', 100);
end


function m = metricas(r, prueba)
% Desvío: en la variable que cambia de consigna, el sobrepaso (al subir y al bajar);
% en las otras, la mayor distancia a su consigna desde el primer cambio.
% Asentamiento: desde el último cambio de consigna hasta quedar dentro de la banda
% (+-1 % en nivel, +-0,5 °C en temperatura); inf si no entra antes del final.
% Oscilación: pico a pico en los últimos 5 min.
t  = r.t;  dt = t(2) - t(1);
c  = find(diff(r.SP_n) ~= 0 | diff(r.SP_t) ~= 0 | diff(r.SP_f) ~= 0) + 1;
i1 = c(1):c(2)-1;  i2 = c(2):numel(t);
eLT = r.LT - r.SP_n;  eTT = r.TT - r.SP_t;
if strcmp(prueba, 'nivel')
    m.LT_desv = max([max(r.LT(i1)) - r.SP_n(c(1)), r.SP_n(end) - min(r.LT(i2)), 0]);
else
    m.LT_desv = max(abs(eLT(c(1):end)));
end
if strcmp(prueba, 'temperatura')
    m.TT_desv = max([max(r.TT(i1)) - r.SP_t(c(1)), r.SP_t(end) - min(r.TT(i2)), 0]);
else
    m.TT_desv = max(abs(eTT(c(1):end)));
end
m.LT_asent1 = asentamiento(abs(eLT(i1)) > 1, dt);      % tras el primer cambio
m.TT_asent1 = asentamiento(abs(eTT(i1)) > 0.5, dt);
m.LT_asent2 = asentamiento(abs(eLT(i2)) > 1, dt);      % tras el segundo
m.TT_asent2 = asentamiento(abs(eTT(i2)) > 0.5, dt);
fin = t > t(end) - 300;
m.LT_oscil = max(r.LT(fin)) - min(r.LT(fin));
m.TT_oscil = max(r.TT(fin)) - min(r.TT(fin));
m.FV03_min = min(r.FV03);  m.FV03_max = max(r.FV03);
m.FV01_min = min(r.FV01);  m.FV01_max = max(r.FV01);
end

function ta = asentamiento(fuera, dt)
i = find(fuera, 1, 'last');
if isempty(i), ta = 0; elseif i == numel(fuera), ta = inf; else, ta = i * dt; end
end
