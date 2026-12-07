% COMPARAR_VERSIONES  Compara los modelos actuales de nivel y temperatura con
% una versión anterior guardada en ..\Modelos\versiones\<fecha>.
%
%   Nivel:       error de la predicción a 60 s, en % de nivel.
%   Temperatura: error de la simulación libre, en °C (solo se le da la
%                temperatura inicial). Cada versión usa su propio modelo de
%                nivel para calcular el agua fría.
%
% La columna "uso" dice para qué se usó cada ensayo en la versión ACTUAL:
% ent = entrenamiento, val = validación, -- = no se usó.
% Ejecutar después de paso1, paso3 y paso4.

clear; clc; close all
version = '2026-10-15_avance3';                 % versión anterior a comparar
aqui    = fileparts(mfilename('fullpath'));
dirM    = fullfile(aqui, '..', 'Modelos');
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');

A.N = load(fullfile(dirM, 'versiones', version, 'anfis_nivel.mat'));          % antes
A.T = load(fullfile(dirM, 'versiones', version, 'anfis_temperatura.mat'));
B.N = load(fullfile(dirM, 'anfis_nivel.mat'));                                % ahora
B.T = load(fullfile(dirM, 'anfis_temperatura.mat'));

%% 1. Nivel
%     nombre, desde [s], hasta [s], FV_04 si falta, uso en la versión actual
LN = {"E07A", 0, inf, [], 'ent'; "E08", 0, inf, [], 'ent'
      "E07", 0, inf, [], 'val'; "E07B", 0, inf, [], 'val'; "E09", 0, inf, [], 'val'
      "abierto_7_10", 120, inf, [], 'val'; "E03", 0, inf, [], 'val'; "E05A", 0, inf, [], 'val'
      "E05B", 0, inf, [], 'val'; "E06B", 0, inf, [], 'val'; "E06C", 0, inf, [], 'val'
      "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0, inf, [], 'val'
      "Prueba flujo subidas grandes, FV 04 30%", 0, inf, 30, 'val'
      "Ensayo 00 nivel 80 y temp 30°", 0, inf, [], 'val'; "Ensayo 00 nivel 50 y temp 15°", 0, inf, [], 'val'
      "Nivel 80 temperatura 25", 0, inf, [], 'val'
      "P2", 0, inf, [], 'ent'; "P3", 0, inf, [], 'ent'; "P6", 0, inf, [], 'ent'; "P8", 0, inf, [], 'ent'
      "P9", 0, inf, [], 'ent'; "P1", 0, inf, [], 'val'; "P4", 0, inf, [], 'val'; "P5", 0, inf, [], 'val'
      "P7", 0, inf, [], 'val'; "P10", 0, inf, [], 'val'};
fprintf('NIVEL: error de la predicción a 60 s [%% de nivel]\n%-34s %4s %8s %8s\n', 'Ensayo', 'uso', 'antes', 'ahora');
rn = zeros(size(LN, 1), 2);
for i = 1:size(LN, 1)
    P = preparar_nivel(E(nombres == LN{i,1}), LN{i,2}, LN{i,3}, LN{i,4});
    rn(i, :) = [err60(P, A.N) err60(P, B.N)];
    fprintf('%-34s %4s %8.2f %8.2f\n', extractBefore(LN{i,1} + blanks(34), 35), LN{i,5}, rn(i, :));
end
v = strcmp(LN(:, 5), 'val');
fprintf('%-34s %4s %8.2f %8.2f\n\n', 'Promedio de validación', '', mean(rn(v, :)));

%% 2. Temperatura
LT = {"E09", 0, 'ent'; "E06", 0, 'ent'; "E06A", 0, 'ent'; "E04A", 0, 'ent'; "E02B", 0, 'ent'
      "E05A", 0, 'ent'; "E05B", 0, 'ent'; "abierto_1_10", 20.8*60, 'ent'
      "E03", 0, 'val'; "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0, 'val'
      "Nivel 80 temperatura 25", 0, 'val'; "Ensayo 00 nivel 50 y temp 25°", 0, 'val'; "E06C", 0, 'val'
      "E07", 0, 'val'; "E07A", 0, 'val'; "E07B", 0, 'val'; "E08", 0, 'val'
      "P2", 0, 'ent'; "P3", 0, 'ent'; "P6", 0, 'ent'; "P8", 0, 'ent'; "P9", 0, 'ent'
      "P1", 0, 'val'; "P4", 0, 'val'; "P5", 0, 'val'; "P7", 0, 'val'; "P10", 0, 'val'
      "abierto_7_10", 0, '--'; "abierto_29_09", 0, '--'};
fprintf('TEMPERATURA: error de la simulación libre [°C]\n%-34s %4s %8s %8s\n', 'Ensayo', 'uso', 'antes', 'ahora');
rt = zeros(size(LT, 1), 2);
for i = 1:size(LT, 1)
    e = E(nombres == LT{i,1});
    rt(i, :) = [err_temp(e, LT{i,2}, A) err_temp(e, LT{i,2}, B)];
    fprintf('%-34s %4s %8.2f %8.2f\n', extractBefore(LT{i,1} + blanks(34), 35), LT{i,3}, rt(i, :));
end
v = strcmp(LT(:, 3), 'val');  o = strcmp(LT(:, 3), '--');
fprintf('%-34s %4s %8.2f %8.2f\n', 'Promedio de validación', '', mean(rt(v, :)));
fprintf('%-34s %4s %8.2f %8.2f\n', 'Promedio de otros días', '', mean(rt(o, :)));

%% 3. Figura
figure('Position', [50 50 1400 750]);
tiledlayout(2, 2);
nexttile;
u = (0:0.5:60)';
plot(u, max(evalfis(A.N.fis, u), 0) / (1 + A.N.c4 * 30), 'k--', u, max(evalfis(B.N.fis, u), 0) / (1 + B.N.c4 * 30), 'b', 'LineWidth', 1.5); grid on
legend('antes', 'ahora', 'Location', 'northwest'); xlabel('FV\_01 [%]'); ylabel('entra [% de nivel/min]');
title('Curva de FV\_01 con FV\_04 = 30 %');
nexttile;
u = (0:0.25:40)';
plot(u, max(evalfis(A.T.fis, u), 0), 'k--', u, max(evalfis(B.T.fis, u), 0), 'b', 'LineWidth', 1.5); grid on
legend('antes', 'ahora', 'Location', 'northwest'); xlabel('FV\_03 [%]'); ylabel('calor [%/min]');
title('Curva de FV\_03');
nexttile([1 2]);
e = E(nombres == "E09");
[~, Ta, Tm, t] = err_temp(e, 0, A);  [~, Tb] = err_temp(e, 0, B);
P = preparar_temp(e, 0, B);
plot(t, Tm, 'k', t, Ta, 'k--', t, Tb, 'b', 'LineWidth', 1.2); grid on; ylabel('TT\_01 [°C]'); xlabel('min');
yyaxis right; plot(t, P.u3, 'm:'); ylabel('FV\_03 [%]'); ylim([0 40]);
legend('medido', 'modelo antes', 'modelo ahora', 'FV\_03', 'Location', 'northwest');
title('E09: escalera de FV\_03 con FV\_04 = 30 %');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'comparacion_versiones.png'), 'Resolution', 110);


%% ---------- funciones locales ----------
function P = preparar_nivel(e, t0, t1, fv04)
% Igual que en paso3: bloques de 5 s, FT_01 = 0 con la descarga cerrada.
Ts = 5;
d = e.datos(e.t >= t0 & e.t <= t1, :);
d = d(d.FV_01 <= 100, :);
if ~ismember('FT_01', d.Properties.VariableNames), d.FT_01 = repmat(44.3, height(d), 1); end
d.FT_01(d.FV_02 < 5) = 0;
if ~ismember('FV_04', d.Properties.VariableNames), d.FV_04 = repmat(fv04, height(d), 1); end
m = round(Ts / e.Ts);  n = floor(height(d) / m) * m;
b = @(x) mean(reshape(x(1:n), m, []), 1)';
P.h = b(d.LT_01);  u = b(d.FV_01);  q = b(d.FT_01);  u4 = b(d.FV_04);
P.u = u(1:end-1);  P.q = q(1:end-1);  P.u4 = u4(1:end-1);
end

function e60 = err60(P, N)
% Error de la predicción a 60 s con el modelo de nivel N.
Ts = 5;  H = 12;
dh = (Ts / 60) * (max(evalfis(N.fis, P.u), 0) ./ (1 + N.c4 * P.u4) - N.kq * P.q);
k0 = (1:H:numel(P.h) - H)';
dm = arrayfun(@(k) P.h(k + H) - P.h(k), k0);
dp = arrayfun(@(k) sum(dh(k:k + H - 1)), k0);
e60 = sqrt(mean((dp - dm).^2));
end

function P = preparar_temp(e, t0, M)
% Igual que en paso4: bloques de 5 s; el agua fría sale del modelo de nivel de M.
Ts = 5;
d = e.datos(e.t >= t0, :);
m = round(Ts / e.Ts);  n = floor(height(d) / m) * m;
b = @(x) mean(reshape(x(1:n), m, []), 1)';
P.T  = b(d.TT_01);
P.u3 = b(d.FV_03);
P.G  = max(evalfis(M.N.fis, b(d.FV_01)), 0) ./ (1 + M.N.c4 * b(d.FV_04));
P.h  = max(b(d.LT_01), 0);
end

function [err, Tsim, Tmed, t] = err_temp(e, t0, M)
% Simulación libre de la temperatura con la versión M.
P = preparar_temp(e, t0, M);  par = M.T.par;
Q = max(evalfis(M.T.fis, P.u3), 0);
Tsim = P.T;
for k = par.d + 1 : numel(P.T)
    T1 = Tsim(k - 1);
    Tsim(k) = T1 + (par.Ts / 60) * ((P.G(k - 1) + par.ka) * (par.Tc - T1) + Q(k - par.d) * (par.Th - T1)) / (P.h(k - 1) + par.h0);
end
k   = par.d + 1 : numel(P.T);
err = sqrt(mean((P.T(k) - Tsim(k)).^2));
Tmed = P.T;  t = (0:numel(P.T) - 1)' * par.Ts / 60;
end
