% PASO 11 - Supervisor de flujo para la temperatura (estrategia MIMO flujo-temperatura)
%
% Las pruebas del 21/10 (T50_21oct_flujo_bajo) y del 02/11 (prueba11_2)
% mostraron que FV_03 mueve la temperatura solo ~2 °C entre el mínimo del
% calefont (~14 %) y ~22 %, mientras que bajar el flujo de 85 a 33 la sube
% ~7 °C: en estacionario entra tanta agua fría como sale. La estrategia:
%   - FV_03 hace el ajuste fino, limitada a [umin_t, umax_t] = [14, 22] %
%   - el supervisor difuso SUP_FT (en simular_plc) mueve la consigna de flujo
%     cuando FV_03 se queda sin margen, dentro de [ft_min, ft_max]
% Se compara con la sintonía de paso10 (FV_03 entre 10 y 100 %) y con esa
% misma sintonía limitada a [14, 22] sin supervisor, en dos plantas: el
% modelo actual (agua fría a 16,5 °C) y un día con el agua fría a 18,5 °C
% (el controlador no se entera: usa las tablas del modelo nominal).
% Ejecutar antes paso10_sintonia.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
addpath(fullfile(aqui, '..', 'Modelos'));
ci = leer_ci(fullfile(aqui, '..', '..', 'MainProgram_Program (1).L5X'));
cargar_modelos;                                  % (borra S al terminar)
S  = load(fullfile(aqui, '..', 'Datos', 'sintonia.mat'));
ruido = struct('LT', 0.5, 'FT', 0.3, 'TT', 0.015);

% --- configuraciones
base = S.sintonia;  base.TT0 = 30;
limitada = base;  limitada.umin_t = 14;  limitada.umax_t = 22;
superv = limitada;  superv.sw_sup = 1;
superv.Ke_sup = 0.5;                  % 2 °C de error = 1
superv.Ku_sup = 2 / 60;               % hasta 2 unidades de flujo por minuto
superv.ft_min = 20;                   % bajo ~20 el FT_01 no es confiable (zona muerta de FV_02)
superv.ft_max = 85;
configs = {'paso10 (FV_03 10-100 %)', base; 'FV_03 14-22 % sin supervisor', limitada; 'FV_03 14-22 % + supervisor', superv};

% --- prueba: flujo del operador fijo en ~44, nivel 50, escalones de temperatura
%     36 °C no se alcanza con FV_03 a FT 44; 26 °C queda bajo el piso del calefont
Tfin = 110 * 60;
cons = @(t) struct('SP_n', 50, 'dSP_f', 0, ...
    'SP_t', 30 + 6 * (t >= 300 & t < 2700) - 4 * (t >= 2700 & t < 5100));
plantas = [Tc 18.5];

R = struct();
fprintf('%-32s %-6s %8s %8s %8s %8s %12s %12s\n', 'configuración', 'Tc', 'IAE[°C·min]', 'e36', 'e26', 'e30', 'FT [min,max]', 'FV03 [min,max]');
for p = 1:numel(plantas)
    for c = 1:size(configs, 1)
        r = simular_plc(ci, configs{c, 2}, cons, Tfin, 0.1, ruido, fis_flujo, d_flujo, ff, kq, c4, plantas(p), Th, h0, ka, ret_temp, 30);
        R(p, c).r = r;
        t = r.t / 60;
        e  = r.SP_t - r.TT;
        fin = @(t1) mean(e(t > t1 - 3 & t <= t1));            % error medio de los últimos 3 min de cada escalón
        R(p, c).IAE = sum(abs(e)) * 0.1 / 60;
        R(p, c).efin = [fin(45) fin(85) fin(110)];
        fprintf('%-32s %-6.1f %8.1f %8.2f %8.2f %8.2f   [%4.0f,%4.0f]   [%5.1f,%5.1f]\n', configs{c, 1}, plantas(p), R(p, c).IAE, ...
            R(p, c).efin, min(r.FT), max(r.FT), min(r.FV03), max(r.FV03));
    end
end
save(fullfile(aqui, '..', 'Datos', 'supervisor_flujo.mat'), 'R', 'configs', 'plantas', 'superv');

% --- figuras: una por planta
colores = {[0.55 0.55 0.55], [0.85 0.5 0], [0 0.45 0.8]};
for p = 1:numel(plantas)
    figure('Position', [40 40 1300 850]);  tiledlayout(4, 1, 'TileSpacing', 'compact');
    nexttile; hold on; grid on; box on
    for c = 1:3, plot(R(p, c).r.t / 60, R(p, c).r.TT, 'Color', colores{c}, 'LineWidth', 1.1 + 0.4 * (c == 3)); end
    plot(R(p, 1).r.t / 60, R(p, 1).r.SP_t, 'r--');  ylabel('TT\_01 [°C]');
    legend([configs(:, 1); {'consigna'}], 'Location', 'northeast');
    title(sprintf('Supervisor de flujo para la temperatura (agua fría a %.1f °C)', plantas(p)));
    nexttile; hold on; grid on; box on
    for c = 1:3, plot(R(p, c).r.t / 60, R(p, c).r.FT, 'Color', colores{c}); end
    ylabel('FT\_01');
    nexttile; hold on; grid on; box on
    for c = 1:3, plot(R(p, c).r.t / 60, R(p, c).r.FV03, 'Color', colores{c}); end
    ylabel('FV\_03 [%]');  ylim([8 40]);
    nexttile; hold on; grid on; box on
    for c = 1:3, plot(R(p, c).r.t / 60, R(p, c).r.LT, 'Color', colores{c}); end
    ylabel('LT\_01 [%]');  xlabel('min');
    exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', sprintf('supervisor_flujo_Tc%.0f.png', 10 * plantas(p))), 'Resolution', 110);
end
