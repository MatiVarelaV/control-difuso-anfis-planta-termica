% PASO 3 - Modelo del nivel, con el efecto de FV_04
%
%   LT(k) = LT(k-1) + (Ts/60) * [ g(FV_01) / (1 + c4*FV_04) - kq * FT_01 ]      (todo en k-1)
%
%   g  : ANFIS de una entrada, limitado a >= 0. Lo que entra por FV_01 con la
%        chaqueta cerrada, en % de nivel por minuto (la parte no lineal).
%   c4 : cuánto le quita FV_04 a ese caudal, porque la chaqueta saca agua de
%        la misma línea fría. Con FV_04 = 30 % entra 1/(1 + 30*c4) de lo normal.
%   kq : % de nivel por minuto que saca cada unidad de FT_01.
%
% El coeficiente de LT(k-1) es 1 porque el estanque es un integrador: con las
% válvulas cerradas el nivel no se mueve. Ejecutar antes paso1.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');

Ts = 5;      % s. Se promedia en bloques de 5 s: el LT_01 tiene oleaje de +-0,5 %

%% 1. Ensayos: nombre, desde [s], hasta [s], FV_04 si el archivo no la grabó
% Del 1/10 solo se usa lo posterior al minuto 20,7 (antes la descarga no seguía
% a FV_02) y un tramo con ambas válvulas cerradas, que fija g(0) = 0.
ENT = {"abierto_1_10",  20.7*60, inf,     []
       "abierto_1_10",  6.9*60,  10.8*60, []
       "abierto_29_09", 0,       inf,     []
       "E02B",          0,       inf,     []
       "E04A",          0,       inf,     []
       "E06",           0,       inf,     []
       "E06A",          0,       inf,     []
       "escalon flujo 5 en 5%,FV04=30", 0, inf, 30
       "Ensayo 00 nivel 50 y temp 30°", 0, inf, []
       "Ensayo 00 nivel 20 y temp 30°", 0, inf, []
       "E07A",          0,       inf,     []          % 13/10: escalones de FV_01
       "E08",           0,       inf,     []          % 13/10: escalones de FV_04 con FV_01 fija
       "P2",            0,       inf,     []          % 21/10, lazo abierto: FV_01 23,5 y FV_04 20
       "P3",            0,       inf,     []          % 21/10: FV_01 23,5 y FV_04 40
       "P6",            0,       inf,     []          % 21/10: FV_01 20 (el nivel baja a 21 %)
       "P8",            0,       inf,     []          % 21/10: escalera de FV_01 22-30-22
       "P9",            0,       inf,     []};        % 21/10: escalones de FV_04 de 10 a 40
VAL = {"E07",           0,       inf,     []          % 13/10
       "E07B",          0,       inf,     []          % 13/10
       "E09",           0,       inf,     []          % 13/10: FV_04 = 30 %, nivel controlado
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
       "Nivel 80 temperatura 25",       0, inf, []
       "P1",            0,       inf,     []          % 21/10, lazo abierto: FV_01 23,5 y FV_04 30
       "P4",            0,       inf,     []          % 21/10: FV_01 22 y FV_04 20
       "P5",            0,       inf,     []          % 21/10: FV_01 25 y FV_04 40
       "P7",            0,       inf,     []          % 21/10: escalón de FV_02 20-30-20
       "P10",           0,       inf,     []};        % 21/10: FV_01 22 -> 28 con FV_04 20
% Ensayos que no grabaron FV_04 y no se sabe dónde estaba: solo se revisan al final
SIN = {"nyf_20", 0, inf; "nyf_5", 0, inf; "nyf_15", 0, inf
       "nivel_flujo_1_10_2", 150, inf; "nivel_flujo_29_09_1", 120, inf};

% Modelo final (31/10): se entrena con TODOS los ensayos de ENT y VAL. La
% validación cruzada por día del paso 4b mostró que así se equivoca algo menos
% en un día que no vio (2,31 % a 60 s, contra 2,47 % con la división), y esa es
% la medida honesta del error. Desde aquí, los errores "de validación" que se
% imprimen son sobre datos usados en el entrenamiento. Con usar_todo = false
% se vuelve a la división entrenamiento / validación.
usar_todo = true;
if usar_todo, ENT = [ENT; VAL]; end

T = juntar(E, nombres, ENT, Ts);     % u = FV_01, q = FT_01, u4 = FV_04, v = dLT/dt [%/min]
V = juntar(E, nombres, VAL, Ts);

%% 2. c4 y kq por mínimos cuadrados, con funciones de pertenencia fijas
% Para cada c4 de prueba se resuelve  v = sum_j c_j*w_j(FV_01)/(1 + c4*FV_04) - kq*q
% (el mismo M\y de anfis_01.m) y se elige el c4 de menor error.
centros = [0 13 17 21 26 32 40 52];              % más juntos donde la curva es más empinada
anchos  = 0.55 * gradient(centros);
W = exp(-(T.u - centros).^2 ./ (2 * anchos.^2));
W = W ./ sum(W, 2);

mejor = inf;
for c = 0 : 0.0005 : 0.016
    M   = [W ./ (1 + c * T.u4), T.q];
    th  = M \ T.v;
    err = sqrt(mean((M * th - T.v).^2));
    if c == 0, th_sin = th; end                         % c4 = 0: el modelo sin FV_04
    if err < mejor, mejor = err; c4 = c; th0 = th; end
end
kq = -th0(end);
fprintf('c4 = %.4f : con FV_04 en 20 / 40 / 80 %% entra el %.0f / %.0f / %.0f %% de lo que entra con la chaqueta cerrada\n', ...
    c4, 100 ./ (1 + c4 * [20 40 80]));
fprintf('kq = %.3f %% de nivel por minuto, por cada unidad de FT_01\n', kq);

%% 3. ANFIS para g:  entrada FV_01,  salida = lo que tuvo que entrar con la chaqueta cerrada
objetivo = @(D) (D.v + kq * D.q) .* (1 + c4 * D.u4);
n    = numel(centros);
fis0 = sugfis('Name', 'entrada_FV01');
fis0 = addInput(fis0, [0 60], 'Name', 'FV01_km1');
for j = 1:n
    fis0 = addMF(fis0, 'FV01_km1', 'gaussmf', [anchos(j) centros(j)], 'Name', sprintf('A%d', j));
end
fis0 = addOutput(fis0, [-10 80], 'Name', 'entrada');
for j = 1:n
    fis0 = addMF(fis0, 'entrada', 'constant', th0(j), 'Name', sprintf('c%d', j));   % orden cero
end
fis0 = addRule(fis0, [(1:n)' (1:n)' ones(n, 2)]);

opc = anfisOptions('InitialFIS', fis0, 'EpochNumber', 40, 'ValidationData', [V.u, objetivo(V)]);
[~, errEnt, ~, fis, errVal] = anfis([T.u, objetivo(T)], opc);
fis.Inputs(1).Range = [0 100];       % anfis lo había recortado al rango de los datos

% Por FV_01 no puede salir agua: en la banda muerta (FV_01 < 14 %) el ajuste
% deja valores algo negativos, así que la salida del ANFIS se limita a >= 0.
g       = @(u) max(evalfis(fis, u), 0);
entrada = @(u, u4) g(u) ./ (1 + c4 * u4);            % lo que entra de verdad

%% 4. Resultado: curva de FV_01 con la chaqueta cerrada y con FV_04 = 30 % (condición de trabajo)
uu = [0 10 13 15 18 20 22 25 30 35 40 50]';
fprintf('\n   FV_01 [%%]   entra con FV_04 = 0   con FV_04 = 30   [%% de nivel/min]\n');
fprintf('   %7.0f   %17.1f   %14.1f\n', [uu, entrada(uu, 0), entrada(uu, 30)]');

%% 5. Validación: predicción a 60 s (un integrador sin corrección siempre deriva,
%     así que se parte del nivel medido, se deja al modelo solo 60 s y se compara)
H = round(60 / Ts);
gs = @(u) max(exp(-(u - centros).^2 ./ (2 * anchos.^2)) ./ ...
          sum(exp(-(u - centros).^2 ./ (2 * anchos.^2)), 2) * th_sin(1:n), 0);    % curva sin FV_04
fprintf('\n%-32s %7s %18s %18s\n', 'Ensayo de validación', 'FV_04', 'error 60 s sin FV_04', 'error 60 s con FV_04');
medido = [];  modelo = [];  viejo = [];
for i = 1:size(VAL, 1)
    P   = preparar(E(nombres == VAL{i,1}), Ts, VAL{i,2}, VAL{i,3}, VAL{i,4});
    [dm, dp]  = cambio60(P, entrada(P.u, P.u4) - kq * P.q, Ts, H);
    [~,  dp0] = cambio60(P, gs(P.u) + th_sin(end) * P.q, Ts, H);
    fprintf('%-32s %3.0f a %2.0f %16.2f %% %16.2f %%\n', extractBefore(VAL{i,1} + blanks(32), 33), ...
        min(P.u4), max(P.u4), sqrt(mean((dp0 - dm).^2)), sqrt(mean((dp - dm).^2)));
    medido = [medido; dm];  modelo = [modelo; dp];  viejo = [viejo; dp0];       %#ok<AGROW>
    if VAL{i,1} == "E06C", P1 = P; dp1 = dp; dp01 = dp0; end
end
r2 = @(p) 1 - sum((p - medido).^2) / sum((medido - mean(medido)).^2);
fprintf('\nR2 de la predicción a 60 s en validación:  sin FV_04 %.2f   con FV_04 %.2f\n', r2(viejo), r2(modelo));

fprintf('\nEnsayos que no grabaron FV_04 (error a 60 s si hubiera estado en 0 %% o en 10 %%):\n');
for i = 1:size(SIN, 1)
    e0 = zeros(1, 2);  f4 = [0 10];
    for j = 1:2
        P = preparar(E(nombres == SIN{i,1}), Ts, SIN{i,2}, SIN{i,3}, f4(j));
        [dm, dp] = cambio60(P, entrada(P.u, P.u4) - kq * P.q, Ts, H);
        e0(j) = sqrt(mean((dp - dm).^2));
    end
    fprintf('   %-22s %6.2f %%   %6.2f %%\n', SIN{i,1}, e0);
end

%% 6. Figura
figure('Position', [50 50 1400 800]);
tiledlayout(2, 3);
nexttile;
scatter(T.u, T.v + kq * T.q, 6, T.u4, 'filled'); grid on; ylim([-10 70]); xlim([0 56]);
cb = colorbar; cb.Label.String = 'FV\_04 [%]'; clim([0 80]);
xlabel('FV\_01 [%]'); ylabel('lo que entró [% de nivel/min]');
title('Sin corregir: a más FV\_04, menos entra');
nexttile;
plot(T.u, objetivo(T), '.', 'Color', [.7 .7 .7]); hold on
plot(V.u, objetivo(V), '.', 'Color', [.95 .75 .5]);
ug = (0:0.5:56)';
plot(ug, g(ug), 'b', 'LineWidth', 2); grid on; ylim([-10 70]); xlim([0 56]);
legend('entrenamiento', 'validación', 'g: ANFIS', 'Location', 'northwest');
xlabel('FV\_01 [%]'); ylabel('entrada × (1 + c4·FV\_04)');
title(sprintf('Corregido por FV\\_04: una sola curva (c4 = %.4f)', c4));
nexttile;
plot(ug, entrada(ug, 0), ug, entrada(ug, 30), ug, entrada(ug, 80), 'LineWidth', 1.5); grid on
legend('FV\_04 = 0 %', 'FV\_04 = 30 %', 'FV\_04 = 80 %', 'Location', 'northwest');
xlabel('FV\_01 [%]'); ylabel('entra [% de nivel/min]'); title('Curva de FV\_01 según FV\_04');
nexttile;
plot(medido, viejo, '.', 'Color', [.8 .4 .4]); hold on; plot(medido, modelo, 'b.');
plot([-30 25], [-30 25], 'k--'); grid on; axis([-30 25 -30 25]);
legend('sin FV\_04', 'con FV\_04', 'Location', 'northwest');
xlabel('cambio medido en 60 s [%]'); ylabel('cambio del modelo en 60 s [%]');
title(sprintf('Validación: R^2 = %.2f sin FV\\_04, %.2f con FV\\_04', r2(viejo), r2(modelo)));
nexttile([1 2]);
t  = (0:numel(P1.h) - 1)' * Ts / 60;
k0 = (1:H:numel(P1.h) - H)';
plot(t, P1.h, 'k', 'LineWidth', 1); hold on
for j = 1:numel(k0)
    a = plot(t([k0(j) k0(j) + H]), P1.h(k0(j)) + [0 dp01(j)], 'Color', [.8 .4 .4]);
    b = plot(t([k0(j) k0(j) + H]), P1.h(k0(j)) + [0 dp1(j)], 'b', 'LineWidth', 1.2);
end
grid on; xlabel('min'); ylabel('LT\_01 [%]');
yyaxis right; c = plot(t(1:end-1), P1.u4, 'c:'); ylabel('FV\_04 [%]'); ylim([0 100]);
legend([a b c], 'predicción de 60 s sin FV\_04', 'con FV\_04', 'FV\_04', 'Location', 'north');
title('E06C (validación): nivel medido y predicciones de 60 s');

%% 7. Guardar
modelos = fullfile(aqui, '..', 'Modelos');
if ~isfolder(modelos), mkdir(modelos); end
writeFIS(fis, fullfile(modelos, 'anfis_nivel_entrada'));
save(fullfile(modelos, 'anfis_nivel.mat'), 'fis', 'kq', 'c4', 'Ts');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'modelo_nivel.png'), 'Resolution', 110);


%% ---------- funciones locales ----------
function P = preparar(e, Ts, t0, t1, fv04)
% Recorta el ensayo, promedia en bloques de Ts y arma los regresores.
d = e.datos(e.t >= t0 & e.t <= t1, :);
d = d(d.FV_01 <= 100, :);                      % nyf_5 trae 42 s con FV_01 = 150
if ~ismember('FT_01', d.Properties.VariableNames)
    d.FT_01 = repmat(44.3, height(d), 1);      % los "Ensayo 00" no grabaron FT_01: con FV_02 = 20 %
end                                            % marca 44,3 en todos los ensayos que sí lo tienen
d.FT_01(d.FV_02 < 5) = 0;                      % con la descarga cerrada el FT_01 no marca cero
if ~ismember('FV_04', d.Properties.VariableNames)
    d.FV_04 = repmat(fv04, height(d), 1);      % ensayos que no grabaron FV_04
end
m = round(Ts / e.Ts);
n = floor(height(d) / m) * m;
bloque = @(x) mean(reshape(x(1:n), m, []), 1)';
P.h  = bloque(d.LT_01);
u    = bloque(d.FV_01);   q = bloque(d.FT_01);   u4 = bloque(d.FV_04);
P.u  = u(1:end-1);                             % FV_01(k-1)
P.q  = q(1:end-1);                             % FT_01(k-1)
P.u4 = u4(1:end-1);                            % FV_04(k-1)
P.v  = diff(P.h) / Ts * 60;                    % [LT(k) - LT(k-1)] en % por minuto
end

function T = juntar(E, nombres, lista, Ts)
T = table();
for i = 1:size(lista, 1)
    P = preparar(E(nombres == lista{i,1}), Ts, lista{i,2}, lista{i,3}, lista{i,4});
    T = [T; table(P.u, P.q, P.u4, P.v, 'VariableNames', {'u', 'q', 'u4', 'v'})];   %#ok<AGROW>
end
end

function [dm, dp] = cambio60(P, v_modelo, Ts, H)
% Cambio de nivel en 60 s: medido (dm) y según el modelo (dp), en tramos seguidos.
dh = (Ts / 60) * v_modelo;
k0 = (1:H:numel(P.h) - H)';
dm = arrayfun(@(k) P.h(k + H) - P.h(k), k0);
dp = arrayfun(@(k) sum(dh(k:k + H - 1)), k0);
end
