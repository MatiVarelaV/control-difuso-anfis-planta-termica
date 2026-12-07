% PASO 4b - Validación cruzada por día de los modelos de nivel y temperatura
%
% Pregunta: ¿se obtiene un mejor modelo entrenando con TODOS los ensayos?
% Para responderla sin engañarse, cada día de ensayos se deja afuera una vez:
%   A = se entrena solo con los ensayos de entrenamiento de la división de los
%       pasos 3 y 4, sin los de ese día;
%   B = se entrena con todos los ensayos de los demás días;
% y ambos se evalúan en el día que quedó afuera, que ninguno de los dos vio.
% Si B se equivoca menos que A, conviene entrenar el modelo final con todo.
%
% Ajuste: el mismo de los pasos 3 y 4 con las curvas por mínimos cuadrados
% (sin la pasada de anfis, que en ambos casos cambia muy poco). En temperatura
% se usa una grilla algo más gruesa de constantes para que sea rápido.
% Ejecutar después de paso1, paso3 y paso4.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');
N = load(fullfile(aqui, '..', 'Modelos', 'anfis_nivel.mat'));
dia = @(nm) dateshift(E(nombres == nm).inicio, 'start', 'day');

%% =============================== TEMPERATURA ===============================
Ts = 5;
g  = @(u, u4) max(evalfis(N.fis, u), 0) ./ (1 + N.c4 * u4);     % agua fría que entra (paso 3)
% nombre, desde [s], ¿en el entrenamiento de la división actual?  (E06B se deja
% fuera: su temperatura cae 4 °C sin que cambie ninguna válvula)
LT = {"E04A", 0, 1; "E02B", 0, 1; "E05A", 0, 1; "E05B", 0, 1
      "Ensayo 00 nivel 50 y temp 30°", 0, 1; "Ensayo 00 nivel 80 y temp 30°", 0, 1
      "Ensayo 00 nivel 20 y temp 30°", 0, 1; "Ensayo 00 nivel 50 y temp 15°", 0, 1
      "abierto_1_10", 20.8*60, 1; "E06", 0, 1; "E06A", 0, 1; "E09", 0, 1
      "P2", 0, 1; "P3", 0, 1; "P6", 0, 1; "P8", 0, 1; "P9", 0, 1
      "E03", 0, 0; "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0, 0
      "Nivel 80 temperatura 25", 0, 0; "Ensayo 00 nivel 50 y temp 25°", 0, 0; "E06C", 0, 0
      "E07", 0, 0; "E07A", 0, 0; "E07B", 0, 0; "E08", 0, 0
      "P1", 0, 0; "P4", 0, 0; "P5", 0, 0; "P7", 0, 0; "P10", 0, 0
      "abierto_7_10", 0, 0; "abierto_29_09", 0, 0};
P = cargar(E, nombres, LT(:, 1:2), Ts, g);
dT = arrayfun(@(i) dia(LT{i, 1}), 1:size(LT, 1))';
entA = cell2mat(LT(:, 3)) == 1;

centros = [0 9 11 12.5 14 16 19 24 35 60 100];
n = numel(centros);  n0 = sum(centros <= 11);
pert = @(u) interp1(centros, eye(n), min(max(u, 0), 100));
grilla = struct('Tc', [15.5 16 16.5], 'Th', [46 48 50 52 54 58], 'h0', [35 45 55 65 75], 'd', 5:9);

dias = unique(dT);
fprintf('TEMPERATURA: error en simulación libre del día que quedó afuera [°C]\n');
fprintf('%-12s %8s %12s %12s   %s\n', 'día', 'ensayos', 'A: división', 'B: todo', 'constantes de B (Tc, Th, h0, retardo, ka)');
resT = zeros(numel(dias), 2);
for i = 1:numel(dias)
    prueba = dT == dias(i);
    [pA, qA] = ajustar_temp(P(entA & ~prueba), grilla, pert, n0, Ts);
    [pB, qB] = ajustar_temp(P(~prueba), grilla, pert, n0, Ts);
    eA = mean(arrayfun(@(p) rmse_libre(p, pA, @(u) pert(u) * qA), P(prueba)));
    eB = mean(arrayfun(@(p) rmse_libre(p, pB, @(u) pert(u) * qB), P(prueba)));
    resT(i, :) = [eA eB];
    fprintf('%-12s %8d %12.2f %12.2f   %.1f  %.0f  %.0f  %.0f s  %.2f\n', string(dias(i), 'dd/MM'), sum(prueba), eA, eB, ...
        pB.Tc, pB.Th, pB.h0, pB.d * Ts, pB.ka);
end
fprintf('%-12s %8s %12.2f %12.2f\n\n', 'promedio', '', mean(resT));

% --- Estructuras alternativas, entrenando con todos los demás días (como B):
%   base:     V dT/dt = (G + ka)(Tc - T) + qh(FV_03)(Th - T)          (la del paso 4)
%   ambiente: V dT/dt = G (Tc - T) + ka (Ta - T) + qh(FV_03)(Th - T)  (pérdidas hacia el ambiente)
%   potencia: V dT/dt = (G + ka)(Tc - T) + Q(FV_03)                   (calentador de potencia fija:
%             el calor que entra no depende de la temperatura del estanque)
estructuras = {'base', grilla
               'ambiente', setfield(grilla, 'Ta', [18 20 22 24 26])
               'potencia', setfield(rmfield(grilla, 'Th'), 'Th', NaN)};
resE = zeros(numel(dias), size(estructuras, 1));
for s = 1:size(estructuras, 1)
    for i = 1:numel(dias)
        prueba = dT == dias(i);
        [pB, qB] = ajustar_temp(P(~prueba), estructuras{s, 2}, pert, n0, Ts, estructuras{s, 1});
        resE(i, s) = mean(arrayfun(@(p) rmse_libre(p, pB, @(u) pert(u) * qB), P(prueba)));
    end
end
fprintf('TEMPERATURA, estructuras alternativas (entrenando con todos los demás días) [°C]\n%-12s', 'día');
fprintf('%12s', estructuras{:, 1});  fprintf('\n');
for i = 1:numel(dias), fprintf('%-12s', string(dias(i), 'dd/MM'));  fprintf('%12.2f', resE(i, :));  fprintf('\n'); end
fprintf('%-12s', 'promedio');  fprintf('%12.2f', mean(resE));  fprintf('\n\n');

%% ================================== NIVEL ==================================
TsN = 5;  H = round(60 / TsN);
% nombre, desde, hasta, FV_04 si falta, ¿en el entrenamiento de la división actual?
LN = {"abierto_1_10", 20.7*60, inf, [], 1; "abierto_1_10", 6.9*60, 10.8*60, [], 1
      "abierto_29_09", 0, inf, [], 1; "E02B", 0, inf, [], 1; "E04A", 0, inf, [], 1; "E06", 0, inf, [], 1
      "E06A", 0, inf, [], 1; "escalon flujo 5 en 5%,FV04=30", 0, inf, 30, 1
      "Ensayo 00 nivel 50 y temp 30°", 0, inf, [], 1; "Ensayo 00 nivel 20 y temp 30°", 0, inf, [], 1
      "E07A", 0, inf, [], 1; "E08", 0, inf, [], 1; "P2", 0, inf, [], 1; "P3", 0, inf, [], 1
      "P6", 0, inf, [], 1; "P8", 0, inf, [], 1; "P9", 0, inf, [], 1
      "E07", 0, inf, [], 0; "E07B", 0, inf, [], 0; "E09", 0, inf, [], 0; "abierto_7_10", 120, inf, [], 0
      "E03", 0, inf, [], 0; "E05A", 0, inf, [], 0; "E05B", 0, inf, [], 0; "E06B", 0, inf, [], 0
      "E06C", 0, inf, [], 0; "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0, inf, [], 0
      "Prueba flujo subidas grandes, FV 04 30%", 0, inf, 30, 0; "Ensayo 00 nivel 80 y temp 30°", 0, inf, [], 0
      "Ensayo 00 nivel 50 y temp 15°", 0, inf, [], 0; "Nivel 80 temperatura 25", 0, inf, [], 0
      "P1", 0, inf, [], 0; "P4", 0, inf, [], 0; "P5", 0, inf, [], 0; "P7", 0, inf, [], 0; "P10", 0, inf, [], 0};
PN = cell(size(LN, 1), 1);
for i = 1:size(LN, 1), PN{i} = preparar(E(nombres == LN{i, 1}), TsN, LN{i, 2}, LN{i, 3}, LN{i, 4}); end
dN = arrayfun(@(i) dia(LN{i, 1}), 1:size(LN, 1))';
entAN = cell2mat(LN(:, 5)) == 1;
diasN = unique(dN);
fprintf('NIVEL: error de la predicción a 60 s del día que quedó afuera [%% de nivel]\n');
fprintf('%-12s %8s %12s %12s   %s\n', 'día', 'ensayos', 'A: división', 'B: todo', 'c4 y kq de B');
resN = zeros(numel(diasN), 2);
for i = 1:numel(diasN)
    prueba = dN == diasN(i);
    mA = ajustar_nivel(PN(entAN & ~prueba));
    mB = ajustar_nivel(PN(~prueba));
    resN(i, :) = [err60(PN(prueba), mA, TsN, H) err60(PN(prueba), mB, TsN, H)];
    fprintf('%-12s %8d %12.2f %12.2f   %.4f  %.3f\n', string(diasN(i), 'dd/MM'), sum(prueba), resN(i, :), mB.c4, mB.kq);
end
fprintf('%-12s %8s %12.2f %12.2f\n', 'promedio', '', mean(resN));
save(fullfile(aqui, '..', 'Datos', 'validacion_por_dia.mat'), 'resT', 'resN', 'dias', 'diasN');


%% ---------- funciones locales ----------
function P = cargar(E, nombres, lista, Ts, g)
% Igual que en el paso 4: recorte y promedios en bloques de Ts.
for i = size(lista, 1):-1:1
    e = E(nombres == lista{i, 1});
    d = e.datos(e.t >= lista{i, 2}, :);
    m = round(Ts / e.Ts);  n = floor(height(d) / m) * m;
    bloque = @(x) mean(reshape(x(1:n), m, []), 1)';
    P(i).nombre = lista{i, 1};
    P(i).T  = bloque(d.TT_01);
    P(i).u3 = bloque(d.FV_03);
    P(i).G  = g(bloque(d.FV_01), bloque(d.FV_04));
    P(i).h  = max(bloque(d.LT_01), 0);
end
end

function [mejorPar, mejorQ] = ajustar_temp(P, grilla, pert, n0, Ts, estructura)
% Igual que el paso 4: para cada combinación de constantes, curva de FV_03 por
% mínimos cuadrados (monótona, cero bajo 11 %) y se elige la de menor error en
% simulación libre sobre los ensayos de entrenamiento.
if nargin < 6, estructura = 'base'; end
if ~isfield(grilla, 'Ta'), grilla.Ta = NaN; end
n = numel(pert(0));  acum = tril(ones(n - n0));  mejorErr = inf;
for Tc = grilla.Tc, for Th = grilla.Th, for h0 = grilla.h0, for d = grilla.d, for Ta = grilla.Ta
    par = struct('Ts', Ts, 'Tc', Tc, 'Th', Th, 'h0', h0, 'd', d, 'ka', 0, 'Ta', Ta, 'estructura', estructura);
    [A, y] = ecuaciones(P, par, pert);
    th = lsqnonneg([A(:, n0+1:n) * acum, A(:, end)], y);
    q  = [zeros(n0, 1); acum * th(1:end-1)];
    par.ka = th(end);
    err = mean(arrayfun(@(p) rmse_libre(p, par, @(u) pert(u) * q), P));
    if err < mejorErr, mejorErr = err; mejorPar = par; mejorQ = q; end
end, end, end, end, end
end

function [A, y] = ecuaciones(P, par, pert)
% Balance lineal en lo que falta conocer: A*[q; ka] = y.
A = [];  y = [];
for i = 1:numel(P)
    k  = (par.d + 1 : numel(P(i).T))';
    T1 = P(i).T(k - 1);
    V  = P(i).h(k - 1) + par.h0;
    dT = (P(i).T(k) - T1) / (par.Ts / 60);
    [fc, Tp] = terminos(par, T1);
    A  = [A; pert(P(i).u3(k - par.d)) .* fc, Tp - T1];                  %#ok<AGROW>
    y  = [y; V .* dT - P(i).G(k - 1) .* (par.Tc - T1)];                 %#ok<AGROW>
end
end

function [fc, Tp] = terminos(par, T)
% fc: factor del calor de FV_03;  Tp: temperatura hacia la que se pierde calor.
switch par.estructura
    case 'base',     fc = par.Th - T;      Tp = par.Tc;
    case 'ambiente', fc = par.Th - T;      Tp = par.Ta;
    case 'potencia', fc = ones(size(T));   Tp = par.Tc;
end
end

function [err, Tm] = rmse_libre(P, par, qh)
if ~isfield(par, 'estructura'), par.estructura = 'base'; end
n  = numel(P.T);  Q = qh(P.u3);  Tm = P.T;
for k = par.d + 1 : n
    T1 = Tm(k - 1);
    [fc, Tp] = terminos(par, T1);
    Tm(k) = T1 + (par.Ts / 60) * (P.G(k - 1) * (par.Tc - T1) + par.ka * (Tp - T1) ...
            + Q(k - par.d) * fc) / (P.h(k - 1) + par.h0);
end
k   = par.d + 1 : n;
err = sqrt(mean((P.T(k) - Tm(k)).^2));
end

function P = preparar(e, Ts, t0, t1, fv04)
% Igual que en el paso 3.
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
P.v = diff(P.h) / Ts * 60;
end

function M = ajustar_nivel(Ps)
% Igual que el paso 3 (sin la pasada de anfis): c4 por barrido y el resto por mínimos cuadrados.
u = cell2mat(cellfun(@(p) p.u, Ps, 'UniformOutput', false));
q = cell2mat(cellfun(@(p) p.q, Ps, 'UniformOutput', false));
u4 = cell2mat(cellfun(@(p) p.u4, Ps, 'UniformOutput', false));
v = cell2mat(cellfun(@(p) p.v, Ps, 'UniformOutput', false));
M.centros = [0 13 17 21 26 32 40 52];  M.anchos = 0.55 * gradient(M.centros);
W = base_nivel(u, M);
mejor = inf;
for c = 0:0.0005:0.016
    A = [W ./ (1 + c * u4), q];
    th = A \ v;
    err = sqrt(mean((A * th - v).^2));
    if err < mejor, mejor = err; M.c4 = c; M.th = th; end
end
M.kq = -M.th(end);
end

function W = base_nivel(u, M)
W = exp(-(u - M.centros).^2 ./ (2 * M.anchos.^2));
W = W ./ sum(W, 2);
end

function e = err60(Ps, M, Ts, H)
% Error cuadrático medio del cambio de nivel predicho a 60 s.
dm = [];  dp = [];
for i = 1:numel(Ps)
    p = Ps{i};
    vm = max(base_nivel(p.u, M) * M.th(1:end-1), 0) ./ (1 + M.c4 * p.u4) - M.kq * p.q;
    k0 = (1:H:numel(p.h) - H)';
    dm = [dm; arrayfun(@(k) p.h(k + H) - p.h(k), k0)];                     %#ok<AGROW>
    dp = [dp; arrayfun(@(k) sum(vm(k:k + H - 1)) * Ts / 60, k0)];          %#ok<AGROW>
end
e = sqrt(mean((dp - dm).^2));
end
