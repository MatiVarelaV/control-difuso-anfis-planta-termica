% FIGURAS DEL AVANCE 3 - versiones limpias de los resultados para la presentación
%
% No entrena nada: usa los modelos guardados por los pasos 2 a 5 y la
% simulación de los FLC guardada por el paso 8 (Datos/simulacion_flc.mat).
% Imprime los números que se citan en las diapositivas y deja las figuras en
% 08_Resultados/avance3.

clear; clc; close all
aqui   = fileparts(mfilename('fullpath'));
salida = fullfile(aqui, '..', '..', '08_Resultados', 'avance3');
if ~isfolder(salida), mkdir(salida); end
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');
addpath(fullfile(aqui, '..', 'Modelos'));
cargar_modelos;                                % fis_flujo, d_flujo, fis_nivel, kq, c4, Tc, Th, h0, ka, ret_temp, ff
S = load(fullfile(aqui, '..', 'Datos', 'simulacion_flc.mat'));   % R(prueba, configuración)

azul = [2 142 204] / 255;   gris = [0.45 0.45 0.45];   rojo = [0.85 0.25 0.2];
estilo = @(ax) set(ax, 'FontSize', 17, 'LineWidth', 1, 'Box', 'on', 'XGrid', 'on', 'YGrid', 'on', ...
                   'GridAlpha', 0.15, 'Color', 'w');
fit = @(y, yh) 100 * (1 - norm(y - yh) / norm(y - mean(y)));

%% 1. Flujo: validación en simulación libre
e  = E(nombres == "Prueba flujo subidas grandes, FV 04 30%");
q  = e.datos.FT_01;  u = e.datos.FV_02;
yh = q;
for k = d_flujo + 1 : numel(q)
    yh(k) = evalfis(fis_flujo, [yh(k-1) u(k - d_flujo)]);
end
k = d_flujo + 1 : numel(q);
fprintf('Flujo: ajuste en validación %.1f %%\n', fit(q(k), yh(k)));
t = (0:numel(q) - 1)' * e.Ts;
f = figure('Color', 'w', 'Position', [0 0 860 520]);
plot(t, q, 'Color', [0 0 0], 'LineWidth', 1.2); hold on
plot(t, yh, 'Color', azul, 'LineWidth', 2.2);
xlim([0 220]); ylim([0 100]); estilo(gca);
xlabel('tiempo [s]'); ylabel('FT-01');
legend('medido', 'modelo ANFIS', 'Box', 'off', 'Position', [0.40 0.21 0.22 0.15]);
exportgraphics(f, fullfile(salida, 'av3_flujo.png'), 'Resolution', 200);

%% 2. Nivel: curva de FV_01 aprendida por ANFIS, según FV_04
ug = (0:0.25:55)';
gg = @(u4) max(evalfis(fis_nivel, ug), 0) ./ (1 + c4 * u4);
f = figure('Color', 'w', 'Position', [0 0 860 520]);
plot(ug, gg(0), 'Color', gris, 'LineWidth', 2); hold on
plot(ug, gg(30), 'Color', azul, 'LineWidth', 3);
plot(ug, gg(80), '--', 'Color', gris, 'LineWidth', 2);
estilo(gca); xlabel('FV-01 [%]'); ylabel('agua que entra [% de nivel/min]');
legend('FV-04 = 0 %', 'FV-04 = 30 % (operación)', 'FV-04 = 80 %', 'Location', 'northwest', 'Box', 'off');
exportgraphics(f, fullfile(salida, 'av3_nivel.png'), 'Resolution', 200);
fprintf('Nivel: c4 = %.4f, kq = %.3f; con FV_04 = 30 %% entra el %.0f %% del agua\n', c4, kq, 100 / (1 + 30 * c4));

% R2 de la predicción a 60 s en los ensayos de validación del paso 3
VAL = {"E07",           0,       inf,     []          % (misma lista que en el paso 3)
       "E07B",          0,       inf,     []
       "E09",           0,       inf,     []
       "abierto_7_10",  120,     inf,     []
       "E03",           0,       inf,     []
       "E05A",          0,       inf,     []
       "E05B",          0,       inf,     []
       "E06B",          0,       inf,     []
       "E06C",          0,       inf,     []
       "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0, inf, []
       "Prueba flujo subidas grandes, FV 04 30%", 0, inf, 30
       "Ensayo 00 nivel 80 y temp 30°", 0, inf, []
       "Ensayo 00 nivel 50 y temp 15°", 0, inf, []
       "Nivel 80 temperatura 25",       0, inf, []};
medido = [];  modelo = [];
for i = 1:size(VAL, 1)
    P = preparar_nivel(E(nombres == VAL{i, 1}), 5, VAL{i, 2}, VAL{i, 3}, VAL{i, 4});
    v = max(evalfis(fis_nivel, P.u), 0) ./ (1 + c4 * P.u4) - kq * P.q;
    k0 = (1:12:numel(P.h) - 12)';
    medido = [medido; P.h(k0 + 12) - P.h(k0)];                                     %#ok<AGROW>
    modelo = [modelo; arrayfun(@(k) sum(v(k:k + 11)) * 5 / 60, k0)];               %#ok<AGROW>
end
fprintf('Nivel: R2 de la predicción a 60 s en validación %.2f\n', ...
    1 - sum((modelo - medido).^2) / sum((medido - mean(medido)).^2));

%% 3. Temperatura: curva de FV_03 y validación en simulación libre
VALT = {"E03"; "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %"; "Nivel 80 temperatura 25"; ...
        "Ensayo 00 nivel 50 y temp 25°"; "E06C"; "E07"; "E07A"; "E07B"; "E08"};
err = zeros(numel(VALT), 1);
for i = 1:numel(VALT)
    [err(i), P, Tm] = simular_temperatura(E(nombres == VALT{i}), fis_nivel, c4, ff, Tc, Th, h0, ka, ret_temp);
    if i == 2, P02 = P; T02 = Tm; end
end
fprintf('Temperatura: error medio en validación %.2f °C (Ensayo 02A %.2f °C)\n', mean(err), err(2));

f = figure('Color', 'w', 'Position', [0 0 1400 520]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile;
patch([0 11 11 0], [0 0 30 30], [0.93 0.93 0.93], 'EdgeColor', 'none'); hold on
plot(ff.u, ff.qh, 'Color', azul, 'LineWidth', 3);
text(1, 27, 'no calienta', 'FontSize', 16, 'Color', gris);
xlim([0 60]); ylim([0 30]); estilo(gca);
xlabel('FV-03 [%]'); ylabel('calor que entra [% de nivel/min]');
title('Curva de FV-03 (ANFIS)', 'FontWeight', 'normal');
nexttile;
tt = (0:numel(P02.T) - 1)' * 5 / 60;
plot(tt, P02.T, 'k', 'LineWidth', 1.4); hold on
plot(tt, T02, 'Color', azul, 'LineWidth', 2.2);
estilo(gca); xlabel('tiempo [min]'); ylabel('TT-01 [°C]');
legend('medido', 'modelo', 'Location', 'northeast', 'Box', 'off', 'Orientation', 'horizontal');
title('Validación en lazo cerrado (Ensayo 02A)', 'FontWeight', 'normal');
ylim([21 30]);
exportgraphics(f, fullfile(salida, 'av3_temperatura.png'), 'Resolution', 200);

%% 4. FLC del PLC tal cual: cambio de consigna de nivel y de flujo
rN = S.R(1, 1).sim;  rF = S.R(3, 1).sim;
k1 = find(rF.SP_f > rF.SP_f(1) + 1, 1);  k2 = find(rF.SP_f(k1:end) < rF.SP_f(k1) - 1, 1) + k1 - 2;
f = figure('Color', 'w', 'Position', [0 0 1400 520]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile;
plot(rN.t / 60, rN.SP_n, '--', 'Color', rojo, 'LineWidth', 1.6); hold on
plot(rN.t / 60, rN.LT, 'Color', azul, 'LineWidth', 2.4);
xlim([0 30]); ylim([45 70]); estilo(gca); xlabel('tiempo [min]'); ylabel('LT-01 [%]');
legend('consigna', 'nivel', 'Location', 'northeast', 'Box', 'off');
title('Cambio de consigna de nivel', 'FontWeight', 'normal');
nexttile;
ts = rF.t - rF.t(k1);                              % segundos desde el escalón
plot(ts, rF.SP_f, '--', 'Color', rojo, 'LineWidth', 1.6); hold on
plot(ts, rF.FT, 'Color', azul, 'LineWidth', 2.4);
xlim([-10 60]); ylim([40 75]); estilo(gca); xlabel('tiempo desde el escalón [s]'); ylabel('FT-01');
legend('consigna', 'flujo', 'Location', 'southeast', 'Box', 'off');
title('Cambio de consigna de flujo', 'FontWeight', 'normal');
exportgraphics(f, fullfile(salida, 'av3_flc_nivel_flujo.png'), 'Resolution', 200);
% sobrepaso y tiempo de llegada del lazo de flujo en el escalón 44 -> 70
paso = rF.SP_f(k1) - rF.SP_f(1);
fprintf('Flujo: sobrepaso %.1f %% del escalón; llega a +-2 %% del escalón en %.1f s\n', ...
    100 * max(max(rF.FT(k1:k2)) - rF.SP_f(k1), 0) / paso, ...
    (find(abs(rF.FT(k1:k2) - rF.SP_f(k1)) > 0.02 * paso, 1, 'last')) * (rF.t(2) - rF.t(1)));

%% 5. FLC del PLC: temperatura, tal cual y con la sintonía ajustada
rT = S.R(2, 1).sim;  rA = S.R(2, 2).sim;
f = figure('Color', 'w', 'Position', [0 0 1200 640]);
tiledlayout(2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile;
plot(rT.t / 60, rT.SP_t, '--', 'Color', rojo, 'LineWidth', 1.6); hold on
plot(rT.t / 60, rT.TT, 'Color', gris, 'LineWidth', 2);
plot(rA.t / 60, rA.TT, 'Color', azul, 'LineWidth', 2.4);
estilo(gca); ylabel('TT-01 [°C]'); ylim([23.5 30]);
legend('consigna', 'L5X tal cual', 'sintonía ajustada', 'Location', 'northeast', 'Box', 'off', 'Orientation', 'horizontal');
nexttile;
plot(rT.t / 60, rT.FV03, 'Color', gris, 'LineWidth', 2); hold on
plot(rA.t / 60, rA.FV03, 'Color', azul, 'LineWidth', 2.4);
estilo(gca); ylabel('FV-03 [%]'); xlabel('tiempo [min]'); ylim([10 22]);
exportgraphics(f, fullfile(salida, 'av3_flc_temperatura.png'), 'Resolution', 200);

%% 6. Error cuadrado con y sin feedforward de nivel / desacoplador de temperatura (paso 9)
D = load(fullfile(aqui, '..', 'Datos', 'ff_desacoplador.mat'));
coma = @(x) strrep(sprintf('%.2f', x), '.', ',');
naranjo = [0.85 0.5 0];
sinFF = D.R(1);  conFF = D.R(2);                  % nivel: sin y con FF
sinD = D.R(2);  plcD = D.R(4);  conD = D.R(6);    % temperatura (con FF de nivel): sin, s_t del PLC, recomendado
t = sinFF.t / 60;
f = figure('Color', 'w', 'Position', [0 0 1400 520]);
tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
nexttile;
plot(t, sinFF.e2_LT, 'Color', gris, 'LineWidth', 2); hold on
plot(t, conFF.e2_LT, 'Color', azul, 'LineWidth', 2.4);
xlim([0 30]); estilo(gca); xlabel('tiempo [min]'); ylabel('error cuadrado [%^2]');
legend(['sin FF   (RMSE ' coma(sinFF.rmse_LT) ' %)'], ['con FF   (RMSE ' coma(conFF.rmse_LT) ' %)'], ...
       'Box', 'off', 'Position', [0.13 0.62 0.2 0.15]);          % entre los dos picos
title('Nivel: feedforward', 'FontWeight', 'normal');
nexttile;
plot(t, sinD.e2_TT, 'Color', gris, 'LineWidth', 2); hold on
plot(t, plcD.e2_TT, 'Color', naranjo, 'LineWidth', 2);
plot(t, conD.e2_TT, 'Color', azul, 'LineWidth', 2.4);
xlim([0 30]); estilo(gca); xlabel('tiempo [min]'); ylabel('error cuadrado [°C^2]');
legend(['sin desacoplador   (' coma(sinD.rmse_TT) ' °C)'], ['tabla s\_t del PLC   (' coma(plcD.rmse_TT) ' °C)'], ...
       ['tabla s\_t del modelo   (' coma(conD.rmse_TT) ' °C)'], 'Location', 'northwest', 'Box', 'off');
title('Temperatura: desacoplador', 'FontWeight', 'normal');
exportgraphics(f, fullfile(salida, 'av3_ff_desacoplador.png'), 'Resolution', 200);
fprintf('RMSE nivel: sin FF %.2f %%, con FF %.2f %%\n', sinFF.rmse_LT, conFF.rmse_LT);
fprintf('RMSE temperatura: sin desacoplador %.2f, s_t PLC %.2f, s_t modelo %.2f °C\n', sinD.rmse_TT, plcD.rmse_TT, conD.rmse_TT);
fprintf('Figuras guardadas en %s\n', salida);


%% ---------- funciones locales ----------
function P = preparar_nivel(e, Ts, t0, t1, fv04)
% Igual que en el paso 3: recorte, bloques de Ts segundos y regresores en k-1.
d = e.datos(e.t >= t0 & e.t <= t1, :);
d = d(d.FV_01 <= 100, :);
if ~ismember('FT_01', d.Properties.VariableNames), d.FT_01 = repmat(44.3, height(d), 1); end
d.FT_01(d.FV_02 < 5) = 0;
if ~ismember('FV_04', d.Properties.VariableNames), d.FV_04 = repmat(fv04, height(d), 1); end
m = round(Ts / e.Ts);  n = floor(height(d) / m) * m;
bloque = @(x) mean(reshape(x(1:n), m, []), 1)';
P.h = bloque(d.LT_01);
u = bloque(d.FV_01);  q = bloque(d.FT_01);  u4 = bloque(d.FV_04);
P.u = u(1:end-1);  P.q = q(1:end-1);  P.u4 = u4(1:end-1);
end

function [err, P, Tm] = simular_temperatura(e, fis_nivel, c4, ff, Tc, Th, h0, ka, ret)
% Simulación libre como en el paso 4 (bloques de 5 s, nivel y FV_01 medidos).
Ts = 5;  dd = round(ret / Ts);
d = e.datos;  m = round(Ts / e.Ts);  n = floor(height(d) / m) * m;
bloque = @(x) mean(reshape(x(1:n), m, []), 1)';
P.T = bloque(d.TT_01);  P.h = max(bloque(d.LT_01), 0);
G = max(evalfis(fis_nivel, bloque(d.FV_01)), 0) ./ (1 + c4 * bloque(d.FV_04));
Q = interp1(ff.u, ff.qh, min(max(bloque(d.FV_03), 0), 100));
Tm = P.T;
for k = dd + 1 : numel(P.T)
    T1 = Tm(k - 1);
    Tm(k) = T1 + (Ts / 60) * ((G(k - 1) + ka) * (Tc - T1) + Q(k - dd) * (Th - T1)) / (P.h(k - 1) + h0);
end
k = dd + 1 : numel(P.T);
err = sqrt(mean((P.T(k) - Tm(k)).^2));
end
