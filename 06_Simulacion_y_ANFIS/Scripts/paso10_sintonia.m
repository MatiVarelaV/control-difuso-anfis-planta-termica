% PASO 10 - Sintonía de los FLC del PLC sobre la planta identificada
%
% Se ajustan, lazo por lazo, las ganancias de la rutina CI del L5X:
%   flujo:        Ku_f, Kde_f
%   nivel:        Ku_n, Kde_n
%   temperatura:  Ku_t, Kde_t y Ku_c (desacoplador difuso)
% Ke se deja como está: fija el rango de error que el FLC normaliza a +-1.
% En la zona lineal del FLC incremental, Ku*Ke actúa como la ganancia integral
% y Ku*Kde como la proporcional, así que Ku y Kde bastan para mover ambas.
%
% Se parte de la configuración propuesta en el avance 3: feedforward de nivel
% encendido, desacoplador estático con la tabla s_t del modelo, nbde_t = 0,005
% y mínimo de FV_03 en 10 %. Orden: flujo, nivel y temperatura (cada lazo
% perturba al siguiente, y cada uno se sintoniza con los anteriores ya
% sintonizados).
%
% Criterio (por lazo, con la variable de la planta, sin ruido de medición):
%   J = IAE / IAE_base  +  4 * sum(sobrepaso en exceso / tolerancia)^2
%     + 2 * sum(oscilación en exceso / tolerancia)^2  (solo temperatura)
%     + 0,5 * (aumento del recorrido de la válvula respecto de la base)
%     + 0,02 * sum(log(multiplicador)^2)               (desempate: no alejarse sin razón)
% Tolerancias: sobrepaso 5 % del escalón en flujo, 3 % en nivel, 0,3 °C en
% temperatura; oscilación 0,2 °C pico a pico.
% Búsqueda: grilla de multiplicadores (0,33 a 3) y luego Nelder-Mead (fminsearch).
% La temperatura se evalúa con dos versiones del modelo (la actual y la del
% avance 3) y se promedia, para no calzar la sintonía a un solo modelo.
% Ejecutar antes los pasos 1 a 5.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
addpath(fullfile(aqui, '..', 'Modelos'));
ci = leer_ci(fullfile(aqui, '..', '..', 'MainProgram_Program (1).L5X'));
FV04 = 30;
ruido = struct('LT', 0.5, 'FT', 0.3, 'TT', 0.015);

% --- plantas: modelos actuales y versión del avance 3
plantas = cargar_planta('');
plantas(2) = cargar_planta('2026-10-15_avance3');
fprintf('Planta 1 (actual): Tc %.1f  Th %.0f  h0 %.0f  ka %.2f  retardo %.0f s\n', plantas(1).Tc, plantas(1).Th, plantas(1).h0, plantas(1).ka, plantas(1).ret_temp);
fprintf('Planta 2 (avance 3): Tc %.1f  Th %.0f  h0 %.0f  ka %.2f  retardo %.0f s\n\n', plantas(2).Tc, plantas(2).Th, plantas(2).h0, plantas(2).ka, plantas(2).ret_temp);

% --- tablas del FF de nivel y del desacoplador estático según el modelo actual (25 °C)
P1 = plantas(1);  FTp = [0 50 100];
sn_mod = interp1(P1.ff.inv_g_q, P1.ff.inv_g_u, min(P1.kq * FTp * (1 + P1.c4 * FV04), max(P1.ff.inv_g_q)));
st_mod = interp1(P1.ff.inv_qh_q, P1.ff.inv_qh_u, min((P1.kq * FTp + P1.ka) * (25 - P1.Tc) / (P1.Th - 25), max(P1.ff.inv_qh_q)));
fprintf('FF de nivel:          PLC s_n = [%s]   modelo = [%s]\n', num2str(ci.s_n, '%7.2f'), num2str(sn_mod, '%7.2f'));
fprintf('Desacoplador estático: PLC s_t = [%s]   modelo = [%s]\n\n', num2str(ci.s_t, '%7.2f'), num2str(st_mod, '%7.2f'));

base = struct('nbde_t', 0.005, 'Ku_c', 0.1, 'sw_ff_n', 1, 'sw_ff_t', 1, 's_t', st_mod, 'umin_t', 10);

%% Pruebas de cada lazo
pruebas.flujo = struct('Tfin', 240, 'cons', @(t) struct('SP_n', 50, 'SP_t', 25, ...
    'dSP_f', 26 * (t >= 10 & t < 80) - 14 * (t >= 80 & t < 150)));
pruebas.nivel = struct('Tfin', 2700, 'cons', @(t) struct('SP_n', 50 + 15 * (t >= 60 & t < 900), 'SP_t', 25, ...
    'dSP_f', 26 * (t >= 1500 & t < 2100)));
pruebas.temperatura = struct('Tfin', 5400, 'cons', @(t) struct('SP_n', 50 + 15 * (t >= 2400 & t < 3300), ...
    'SP_t', 25 + 3 * (t >= 60 & t < 1200), 'dSP_f', 26 * (t >= 4200 & t < 4800)));

lazos = {'flujo',       {'Ku_f', 'Kde_f'},         1
         'nivel',       {'Ku_n', 'Kde_n'},         1
         'temperatura', {'Ku_t', 'Kde_t', 'Ku_c'}, [1 2]};
niveles = log([1/3 1/2 1 2 3]);
actual = base;                                   % se va completando con lo ya sintonizado
for L = 1:size(lazos, 1)
    lazo = lazos{L, 1};  nombres = lazos{L, 2};  qs = lazos{L, 3};
    fprintf('==================== %s: %s ====================\n', upper(lazo), strjoin(nombres, ', '));
    p0 = cellfun(@(n) valor(actual, ci, n), nombres);
    ctx = struct('lazo', lazo, 'nombres', {nombres}, 'p0', p0, 'base', actual, 'ci', ci, 'prueba', pruebas.(lazo), ...
                 'plantas', plantas(qs), 'ruido', ruido, 'FV04', FV04, 'ref', []);
    % referencia de IAE y recorrido de válvula: la configuración de partida
    [~, ctx.ref] = evaluar(zeros(1, numel(nombres)), ctx);
    % 1) grilla
    G = cell(1, numel(nombres));  [G{:}] = ndgrid(niveles);
    X = cell2mat(cellfun(@(g) g(:), G, 'UniformOutput', false));
    if numel(nombres) == 3, X = X(ismember(X(:, 3), log([1/2 1 2])), :); end   % Ku_c solo en 3 niveles
    Jg = zeros(size(X, 1), 1);
    for i = 1:size(X, 1), Jg(i) = evaluar(X(i, :), ctx); end
    [~, ib] = min(Jg);
    fprintf('grilla (%d puntos): mejor J = %.3f con multiplicadores %s\n', size(X, 1), Jg(ib), mat2str(round(exp(X(ib, :)), 2)));
    % 2) Nelder-Mead desde el mejor punto de la grilla (se desplaza en 10 para que el
    %    simplex inicial de fminsearch sea de ~0,5 en logaritmo, es decir x1,65)
    opc = optimset('MaxFunEvals', 25 * numel(nombres), 'TolX', 0.03, 'TolFun', 0.003, 'Display', 'off');
    z = fminsearch(@(z) evaluar(z - 10, ctx), X(ib, :) + 10, opc);
    x = z - 10;
    [J, m] = evaluar(x, ctx);
    [J0, m0] = evaluar(zeros(size(x)), ctx);
    for i = 1:numel(nombres), actual.(nombres{i}) = p0(i) * exp(x(i)); end
    fprintf('resultado: J %.3f (partida %.3f)\n', J, J0);
    for i = 1:numel(nombres), fprintf('   %-6s %8.4g  ->  %8.4g\n', nombres{i}, p0(i), actual.(nombres{i})); end
    fprintf('   IAE %.1f -> %.1f   sobrepaso %s -> %s   recorrido válvula %.0f -> %.0f\n\n', m0(1).IAE, m(1).IAE, ...
        mat2str(round(m0(1).OS, 2)), mat2str(round(m(1).OS, 2)), m0(1).TV, m(1).TV);
end
sintonia = actual;

%% Comparación final: L5X tal cual, ajustada (avance 3) y sintonizada
ajustada = struct('nbde_t', 0.005, 'Ku_c', 0.1, 'sw_ff_n', 1);
configs = {'L5X tal cual', struct(); 'ajustada (avance 3)', ajustada; 'sintonizada', sintonia};
versiones = {'', '2026-10-15_avance3', '2026-10-14_con_E09', '2026-10-13'};
fprintf('==================== COMPARACIÓN ====================\n');
fprintf('IAE, mayor sobrepaso y oscilación final; planta 1 = modelo actual. Las otras plantas son versiones anteriores del modelo.\n');
R = struct();
for v = 1:numel(versiones)
    Pv = cargar_planta(versiones{v});
    for L = 1:size(lazos, 1)
        lazo = lazos{L, 1};
        fprintf('%-12s planta %-20s', lazo, nombre_version(versiones{v}));
        for c = 1:size(configs, 1)
            ctx = struct('lazo', lazo, 'nombres', {{}}, 'p0', [], 'base', configs{c, 2}, 'ci', ci, 'prueba', pruebas.(lazo), ...
                         'plantas', Pv, 'ruido', ruido, 'FV04', FV04, 'ref', []);
            [~, m, r] = evaluar([], ctx);
            R(v, L, c).m = m;  R(v, L, c).r = r;
            fprintf(' | %s: IAE %6.0f  SP %5.1f  osc %4.2f', configs{c, 1}(1:min(end, 8)), m.IAE, max([m.OS 0]), max([m.osc 0]));
        end
        fprintf('\n');
    end
end
save(fullfile(aqui, '..', 'Datos', 'sintonia.mat'), 'sintonia', 'configs', 'R', 'versiones', 'lazos', 'pruebas', 'st_mod');

%% Valores para la rutina CI
fprintf('\n==================== VALORES PARA LA RUTINA CI ====================\n');
lista = {'Ke_f', 'Kde_f', 'Ku_f', 'Ke_n', 'Kde_n', 'Ku_n', 'Ke_t', 'Kde_t', 'Ku_t', 'nbde_t', 'Ku_c', 'umin_t', 'sw_ff_n', 'sw_ff_t'};
fprintf('%-8s %10s %12s\n', 'tag', 'L5X', 'sintonizado');
for i = 1:numel(lista)
    fprintf('%-8s %10.4g %12.4g\n', lista{i}, ci.(lista{i}), valor(sintonia, ci, lista{i}));
end
fprintf('s_t      [%s]  ->  [%s]\n', num2str(ci.s_t, '%6.2f'), num2str(sintonia.s_t, '%6.2f'));

%% Figuras: una por lazo, planta actual
colores = {[0.45 0.45 0.45], [0.85 0.5 0], [0 0.45 0.8]};
campos = struct('flujo', {{'FT', 'SP_f', 'FV02', 'FT\_01', 'FV\_02 [%]'}}, 'nivel', {{'LT', 'SP_n', 'FV01', 'LT\_01 [%]', 'FV\_01 [%]'}}, ...
                'temperatura', {{'TT', 'SP_t', 'FV03', 'TT\_01 [°C]', 'FV\_03 [%]'}});
for L = 1:size(lazos, 1)
    lazo = lazos{L, 1};  cf = campos.(lazo);
    figure('Position', [40 40 1300 700]);  tiledlayout(2, 1, 'TileSpacing', 'compact');
    nexttile; hold on; grid on; box on
    for c = 1:size(configs, 1)
        r = R(1, L, c).r;  t = r.t / 60;  if strcmp(lazo, 'flujo'), t = r.t; end
        plot(t, r.(cf{1}), 'Color', colores{c}, 'LineWidth', 1.2 + 0.4 * (c == 3));
    end
    plot(t, R(1, L, 1).r.(cf{2}), 'r--');  ylabel(cf{4});
    legend([configs(:, 1); {'consigna'}], 'Location', 'best');
    title(sprintf('Sintonía del lazo de %s (planta identificada actual)', lazo));
    nexttile; hold on; grid on; box on
    for c = 1:size(configs, 1)
        r = R(1, L, c).r;  t = r.t / 60;  if strcmp(lazo, 'flujo'), t = r.t; end
        plot(t, r.(cf{3}), 'Color', colores{c});
    end
    ylabel(cf{5});  if strcmp(lazo, 'flujo'), xlabel('s'); else, xlabel('min'); end
    exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', ['sintonia_' lazo '.png']), 'Resolution', 110);
end


%% ---------- funciones locales ----------
function [J, m, r] = evaluar(x, ctx)
cambios = ctx.base;
for i = 1:numel(ctx.nombres), cambios.(ctx.nombres{i}) = ctx.p0(i) * exp(x(i)); end
J = 0;
for q = 1:numel(ctx.plantas)
    P = ctx.plantas(q);
    r = simular_plc(ctx.ci, cambios, ctx.prueba.cons, ctx.prueba.Tfin, 0.1, ctx.ruido, P.fis_flujo, P.d_flujo, ...
                    P.ff, P.kq, P.c4, P.Tc, P.Th, P.h0, P.ka, P.ret_temp, ctx.FV04);
    m(q) = metricas(ctx.lazo, r);                                     %#ok<AGROW>
    if isempty(ctx.ref), continue, end
    switch ctx.lazo
        case 'flujo',       tol = 5;   Josc = 0;
        case 'nivel',       tol = 3;   Josc = 0;
        case 'temperatura', tol = 0.3; Josc = 2 * sum((max(0, m(q).osc - 0.2) / 0.2).^2);
    end
    J = J + m(q).IAE / ctx.ref(q).IAE + 4 * sum((max(0, m(q).OS - tol) / tol).^2) + Josc ...
          + 0.5 * max(0, m(q).TV / ctx.ref(q).TV - 1);
end
J = J / numel(ctx.plantas) + 0.02 * sum(x.^2) + 100 * any(abs(x) > log(20));
end

function m = metricas(lazo, r)
dt = r.t(2) - r.t(1);
switch lazo
    case 'flujo',       y = r.FT; sp = r.SP_f; u = r.FV02; relativo = true;
    case 'nivel',       y = r.LT; sp = r.SP_n; u = r.FV01; relativo = true;
    case 'temperatura', y = r.TT; sp = r.SP_t; u = r.FV03; relativo = false;
end
m.IAE = sum(abs(sp - y)) * dt;                   % error integrado [unidad·s]
m.TV  = sum(abs(diff(u)));                       % recorrido total de la válvula [%]
c    = find(diff(sp) ~= 0) + 1;                  % cambios de la propia consigna
call = [find(diff(r.SP_n) ~= 0 | diff(r.SP_t) ~= 0 | diff(r.SP_f) ~= 0) + 1; numel(y) + 1];
m.OS = zeros(1, numel(c));
for i = 1:numel(c)
    paso = sp(c(i)) - sp(c(i) - 1);
    fin  = call(find(call > c(i), 1)) - 1;
    m.OS(i) = max(0, max(sign(paso) * (y(c(i):fin) - sp(c(i)))));   % se pasa de la consigna nueva
    if relativo, m.OS(i) = 100 * m.OS(i) / abs(paso); end
end
% oscilación: pico a pico en los 300 s previos a cada cambio y al final
v = round(300 / dt);
k = call(2:end) - 1;  k = k(k > v);
m.osc = arrayfun(@(kk) max(y(kk - v + 1:kk)) - min(y(kk - v + 1:kk)), k)';
if strcmp(lazo, 'flujo'), m.osc = []; end
end

function v = valor(cambios, ci, nombre)
if isfield(cambios, nombre), v = cambios.(nombre); else, v = ci.(nombre); end
end

function P = cargar_planta(version)
% Modelos de planta: los actuales ('') o una versión guardada en Modelos/versiones.
dirM = fullfile(fileparts(mfilename('fullpath')), '..', 'Modelos');
if ~isempty(version), dirM = fullfile(dirM, 'versiones', version); end
S = load(fullfile(dirM, 'anfis_flujo.mat'));  P.fis_flujo = S.fis;  P.d_flujo = S.d;
P.fis_flujo.Inputs(1).Range = [0 100];  P.fis_flujo.Inputs(2).Range = [0 100];
S = load(fullfile(dirM, 'anfis_nivel.mat'));  P.kq = S.kq;  P.c4 = S.c4;
S = load(fullfile(dirM, 'anfis_temperatura.mat'));
P.Tc = S.par.Tc;  P.Th = S.par.Th;  P.h0 = S.par.h0;  P.ka = S.par.ka;  P.ret_temp = S.par.d * S.par.Ts;
S = load(fullfile(dirM, 'ff.mat'));  P.ff = S.ff;
end

function s = nombre_version(v)
if isempty(v), s = 'actual'; else, s = v; end
end
