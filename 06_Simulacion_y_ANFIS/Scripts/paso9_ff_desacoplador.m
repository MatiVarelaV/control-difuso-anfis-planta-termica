% PASO 9 - Feedforward de nivel y desacopladores de temperatura: RMSE y error cuadrado
%
% Prueba: escalón de consigna de flujo 44 -> 70 -> 44, la perturbación que más
% mueve al nivel y a la temperatura. Se simula el programa del PLC sobre la
% planta identificada (simular_plc, igual que en el paso 8).
%
% Nombres. En nivel hay un feedforward de verdad (FF_LT): mide la perturbación,
% FT_01 (el agua que sale), y abre FV_01 antes de que el nivel baje. En
% temperatura no hay una perturbación que medir: el agua que sale no cambia la
% temperatura del estanque. Lo que la cambia es el agua fría que mete el lazo de
% nivel, y compensar el efecto de un lazo sobre otro es desacoplar:
%   FF_TT, tabla s_t (en el PLC, "FF de temperatura") -> desacoplador estático.
%          Con FT_01 anticipa cuánto va a abrir FV_01 y mueve FV_03.
%   FLC_LT_TT, ganancia Ku_c                          -> desacoplador difuso.
%          Mueve FV_03 según el error de nivel.
%
% Todas las corridas usan nbde_t = 0,005 (la corrección del paso 8), para que la
% oscilación del lazo de temperatura no tape el efecto de lo que se compara.
% RMSE y error cuadrado se calculan con la variable de la planta (sin ruido de
% medición) desde el escalón (minuto 2) hasta el final (minuto 40).
% Ejecutar antes los pasos 1 a 5.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
addpath(fullfile(aqui, '..', 'Modelos'));
cargar_modelos;
FV04 = 30;
ci = leer_ci(fullfile(aqui, '..', '..', 'MainProgram_Program (1).L5X'));

% tabla s_t del desacoplador estático calculada con el modelo (a 25 °C, FV_04 = 30 %)
FTp = [0 50 100];
st_mod = interp1(ff.inv_qh_q, ff.inv_qh_u, min((kq * FTp + ka) * (25 - Tc) / (Th - 25), max(ff.inv_qh_q)));

%% 1. Configuraciones
base = struct('nbde_t', 0.005);
conf = {
  % nombre                                        cambios del CI
  'sin FF de nivel, sin desacoplador',             struct('sw_ff_n', 0, 'Ku_c', 0,   'sw_ff_t', 0)
  'con FF de nivel, sin desacoplador',             struct('sw_ff_n', 1, 'Ku_c', 0,   'sw_ff_t', 0)
  'con FF de nivel, desacoplador difuso',          struct('sw_ff_n', 1, 'Ku_c', 0.1, 'sw_ff_t', 0)
  'con FF de nivel, desacoplador estático (s_t del PLC)',    struct('sw_ff_n', 1, 'Ku_c', 0, 'sw_ff_t', 1)
  'con FF de nivel, desacoplador estático (s_t del modelo)', struct('sw_ff_n', 1, 'Ku_c', 0, 'sw_ff_t', 1, 's_t', st_mod)
  'con FF de nivel, difuso + estático (s_t del modelo)',     struct('sw_ff_n', 1, 'Ku_c', 0.1, 'sw_ff_t', 1, 's_t', st_mod)
  'L5X tal cual (referencia)',                     struct()};
consignas = @(t) struct('SP_n', 50, 'SP_t', 25, 'dSP_f', 26 * (t >= 120 & t < 1200));
dt = 0.1;  ruido = struct('LT', 0.5, 'FT', 0.3, 'TT', 0.015);

%% 2. Simulación, RMSE y error máximo
fprintf('%-58s %12s %10s %12s %10s\n', 'configuración', 'RMSE nivel', 'máx |e|', 'RMSE temp.', 'máx |e|');
for c = 1:size(conf, 1)
    cambios = conf{c, 2};
    if c < size(conf, 1)                     % la referencia va sin la corrección de nbde_t
        for f = fieldnames(base)', cambios.(f{1}) = base.(f{1}); end
    end
    r = simular_plc(ci, cambios, consignas, 40 * 60, dt, ruido, fis_flujo, d_flujo, ff, kq, c4, Tc, Th, h0, ka, ret_temp, FV04);
    k = r.t >= 120;
    r.e2_LT = (r.SP_n - r.LT).^2;
    r.e2_TT = (r.SP_t - r.TT).^2;
    r.rmse_LT = sqrt(mean(r.e2_LT(k)));
    r.rmse_TT = sqrt(mean(r.e2_TT(k)));
    r.max_LT = sqrt(max(r.e2_LT(k)));
    r.max_TT = sqrt(max(r.e2_TT(k)));
    R(c) = r;                                                              %#ok<SAGROW>
    fprintf('%-58s %10.3f %% %8.2f %% %10.3f °C %7.2f °C\n', conf{c, 1}, r.rmse_LT, r.max_LT, r.rmse_TT, r.max_TT);
end
nombres = conf(:, 1);
save(fullfile(aqui, '..', 'Datos', 'ff_desacoplador.mat'), 'R', 'nombres', 'st_mod');

%% 3. Figura: nivel con y sin FF; temperatura con y sin desacoplador
coma = @(x, n) strrep(sprintf(['%.' num2str(n) 'f'], x), '.', ',');
t = R(1).t / 60;
figure('Position', [40 40 1400 800]);
tiledlayout(2, 2, 'TileSpacing', 'compact');
nexttile;
plot(t, R(1).LT, 'Color', [.45 .45 .45]); hold on; plot(t, R(2).LT, 'b'); plot(t, R(1).SP_n, 'r--');
grid on; ylabel('LT\_01 [%]'); title('Nivel: con y sin feedforward');
legend('sin FF', 'con FF', 'consigna', 'Location', 'best');
nexttile;
plot(t, R(2).TT, 'Color', [.45 .45 .45]); hold on; plot(t, R(3).TT, 'm'); plot(t, R(4).TT, 'Color', [.85 .5 0]);
plot(t, R(6).TT, 'b'); plot(t, R(2).SP_t, 'r--');
grid on; ylabel('TT\_01 [°C]'); title('Temperatura: con y sin desacoplador (todas con FF de nivel)');
legend('sin desacoplador', 'difuso', 'estático (s\_t del PLC)', 'difuso + estático (s\_t del modelo)', 'consigna', 'Location', 'best');
nexttile;
plot(t, R(1).e2_LT, 'Color', [.45 .45 .45]); hold on; plot(t, R(2).e2_LT, 'b');
grid on; ylabel('error cuadrado [%^2]'); xlabel('min');
legend(['sin FF, RMSE ' coma(R(1).rmse_LT, 2) ' %'], ['con FF, RMSE ' coma(R(2).rmse_LT, 2) ' %'], 'Location', 'best');
nexttile;
plot(t, R(2).e2_TT, 'Color', [.45 .45 .45]); hold on; plot(t, R(3).e2_TT, 'm'); plot(t, R(4).e2_TT, 'Color', [.85 .5 0]);
plot(t, R(6).e2_TT, 'b');
grid on; ylabel('error cuadrado [°C^2]'); xlabel('min');
legend(['sin desacoplador, RMSE ' coma(R(2).rmse_TT, 2) ' °C'], ['difuso, ' coma(R(3).rmse_TT, 2) ' °C'], ...
       ['estático (s\_t PLC), ' coma(R(4).rmse_TT, 2) ' °C'], ['difuso + estático (s\_t modelo), ' coma(R(6).rmse_TT, 2) ' °C'], ...
       'Location', 'best');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'ff_desacoplador.png'), 'Resolution', 100);
