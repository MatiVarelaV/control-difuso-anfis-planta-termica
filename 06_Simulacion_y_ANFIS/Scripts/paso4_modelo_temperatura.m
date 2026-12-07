% PASO 4 - Modelo de la temperatura: balance de mezcla + ANFIS para FV_03
%
%                           (g + ka)*(Tc - TT(k-1)) + qh*(Th - TT(k-1))
%   TT(k) = TT(k-1) + Ts/60 * -------------------------------------------
%                                          LT(k-1) + h0
%
%   g   : agua fría que entra [% de nivel/min]. Es el modelo del paso 3:
%         el ANFIS de FV_01 dividido por (1 + c4*FV_04).
%   qh  = qh(FV_03(k-d)): ANFIS de una entrada. Caudal caliente equivalente
%                         [% de nivel/min] según la apertura de FV_03. Es cero
%                         bajo 11 % y nunca baja al abrir más la válvula.
%   Tc, Th : temperatura del agua fría y del circuito caliente [°C]
%   h0     : volumen que el LT_01 no ve, en % de nivel
%   ka     : pérdidas al ambiente, en las mismas unidades que g
%   d      : retardo de FV_03 en muestras
%
% Ejecutar antes paso1_importar_datos y paso3_modelo_nivel.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');
N = load(fullfile(aqui, '..', 'Modelos', 'anfis_nivel.mat'));
g = @(u, u4) max(evalfis(N.fis, u), 0) ./ (1 + N.c4 * u4);     % agua fría que entra (paso 3)

Ts = 5;      % s

%% 1. Ensayos (nombre, desde [s])
% El ensayo del 1/10 va en el entrenamiento porque es el único que llega a
% 46 °C: sin temperaturas altas no se puede distinguir Th. Se usa desde el
% minuto 20,8 (antes la temperatura no respondía a FV_03).
% Los E06 (FV_03 fija en 14 %) y E09 (escalera de FV_03 de 0 a 15 %) fijan
% cuánto calienta la válvula justo donde empieza a abrir: E06, E06A y E09 van
% al entrenamiento; E06C a la validación.
% Los de OTR no se usan para ajustar nada. El 7/10 y el 29/09 son la prueba
% con otros días. E06B queda aparte porque su temperatura cae 4 °C sin que
% cambie ninguna válvula.
ENT = {"E04A", 0; "E02B", 0; "E05A", 0; "E05B", 0
       "Ensayo 00 nivel 50 y temp 30°", 0; "Ensayo 00 nivel 80 y temp 30°", 0
       "Ensayo 00 nivel 20 y temp 30°", 0; "Ensayo 00 nivel 50 y temp 15°", 0
       "abierto_1_10", 20.8*60; "E06", 0; "E06A", 0
       "E09", 0                   % 13/10: escalera de FV_03 (0-15 %) con FV_04 = 30 % y nivel controlado
       "P2", 0; "P3", 0; "P6", 0; "P8", 0; "P9", 0};   % 21/10: FV_03 fija en 14 %, cambian FV_01, FV_04 y el nivel
VAL = {"E03", 0; "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %", 0
       "Nivel 80 temperatura 25", 0; "Ensayo 00 nivel 50 y temp 25°", 0; "E06C", 0
       "E07", 0; "E07A", 0; "E07B", 0; "E08", 0        % los E07 y E08 son del 13/10
       "P1", 0; "P4", 0; "P5", 0; "P7", 0; "P10", 0};  % 21/10
OTR = {"abierto_7_10", 0; "abierto_29_09", 0; "E06B", 0};

% Modelo final (31/10): se entrena con todos los ensayos salvo E06B. La
% validación cruzada por día del paso 4b mostró que el error en un día que el
% modelo no vio es ~1,4 °C entrenando con la división o con todo, así que el
% modelo final usa toda la información. Esa es la medida honesta del error:
% desde aquí, los errores "de validación" que se imprimen son sobre datos
% usados en el entrenamiento. Con usar_todo = false se vuelve a la división.
usar_todo = true;
if usar_todo, ENT = [ENT; VAL; OTR(string(OTR(:, 1)) ~= "E06B", :)]; end

Pe = cargar(E, nombres, ENT, Ts, g);
Pv = cargar(E, nombres, VAL, Ts, g);
Po = cargar(E, nombres, OTR, Ts, g);

%% 2. Funciones de pertenencia de FV_03 (fijas en esta etapa)
% Son triangulares: cada una sube desde el centro de su vecina izquierda y baja
% hasta el de la derecha, así que en cada apertura actúan a lo más dos reglas
% y la curva queda como una línea quebrada que pasa por las constantes.
% Las reglas centradas en 0, 9 y 11 % no dan calor: bajo 11 % FV_03 no
% calienta (en E09, con 10 % la temperatura no subió nada).
centros = [0 9 11 12.5 14 16 19 24 35 60 100];  % más juntas donde la válvula empieza a abrir
n       = numel(centros);
n0      = sum(centros <= 11);                     % reglas con calor cero
pert    = @(u) interp1(centros, eye(n), min(max(u, 0), 100));   % pertenencias (suman 1)

%% 3. Constantes físicas: se prueban combinaciones y se elige la de menor
%     error en simulación libre sobre los ensayos de entrenamiento.
%     Para cada combinación, qh y ka salen por mínimos cuadrados (>= 0).
%     Además se exige que qh no baje al abrir más la válvula (en vez de
%     buscar q1...qn se buscan sus incrementos, que deben ser >= 0) y que
%     las reglas de 0 a 11 % den calor cero.
acum = tril(ones(n - n0));                   % q de las reglas sobre 11 % = acum * incrementos
mejor.err = inf;
for Tc = [15 15.5 16 16.5 17]
    for Th = [46 48 50 52 54 58]
        for h0 = [15 25 35 45 55 65 75 85]
            for d = 4:10
                par = struct('Ts', Ts, 'Tc', Tc, 'Th', Th, 'h0', h0, 'd', d, 'ka', 0);
                [A, y] = ecuaciones(Pe, par, pert);
                th = lsqnonneg([A(:, n0+1:n) * acum, A(:, end)], y);  % [incrementos de q;  ka]
                q  = [zeros(n0, 1); acum * th(1:end-1)];
                par.ka = th(end);
                qh  = @(u) pert(u) * q;
                err = mean(arrayfun(@(P) rmse_libre(P, par, qh), Pe));
                if err < mejor.err
                    mejor = struct('err', err, 'par', par, 'q', q);
                end
            end
        end
    end
end
par = mejor.par;
fprintf('Tc = %.1f °C   Th = %.0f °C   h0 = %d %%   retardo = %d muestras (%d s)   ka = %.2f\n', ...
    par.Tc, par.Th, par.h0, par.d, par.d * Ts, par.ka);

%% 4. ANFIS para qh:  entrada FV_03(k-d),  salida = caudal caliente que explica cada muestra
[Xe, ye] = datos_qh(Pe, par);
[Xv, yv] = datos_qh(Pv, par);

fis0 = sugfis('Name', 'caliente_FV03');
fis0 = addInput(fis0, [0 100], 'Name', 'FV03_kmd');
pies = [centros(1) - (centros(2) - centros(1)), centros, centros(n) + (centros(n) - centros(n-1))];
for j = 1:n
    fis0 = addMF(fis0, 'FV03_kmd', 'trimf', pies(j:j+2), 'Name', sprintf('A%d', j));
end
fis0 = addOutput(fis0, [0 40], 'Name', 'qh');
for j = 1:n
    fis0 = addMF(fis0, 'qh', 'constant', mejor.q(j), 'Name', sprintf('c%d', j));   % parte de mín. cuadrados
end
fis0 = addRule(fis0, [(1:n)' (1:n)' ones(n, 2)]);

opc = anfisOptions('InitialFIS', fis0, 'EpochNumber', 30, 'ValidationData', [Xv yv]);
[~, ~, ~, fis] = anfis([Xe ye], opc);
fis.Inputs(1).Range = [0 100];
for j = 1:n                                 % anfis puede desordenar los vértices de un triángulo
    fis.Inputs(1).MembershipFunctions(j).Parameters = sort(fis.Inputs(1).MembershipFunctions(j).Parameters);
end
fis0.Inputs(1).Range = [0 100];

% anfis no sabe que la curva no puede bajar ni que bajo 11 % no hay calor:
% si dejó alguna constante por debajo de la anterior, se sube hasta
% igualarla, y las reglas de 0 a 11 % se dejan en cero.
c = cummax(arrayfun(@(m) m.Parameters, fis.Outputs.MembershipFunctions));
c(1:n0) = 0;
for j = 1:n
    fis.Outputs.MembershipFunctions(j).Parameters = c(j);
end

% Se conserva la curva que mejor simula los ensayos de entrenamiento: la de
% anfis o la de mínimos cuadrados (fis0), que es su punto de partida.
errMC = mean(arrayfun(@(P) rmse_libre(P, par, @(u) max(evalfis(fis0, u), 0)), Pe));
errAN = mean(arrayfun(@(P) rmse_libre(P, par, @(u) max(evalfis(fis,  u), 0)), Pe));
fprintf('\nError medio en entrenamiento:  mínimos cuadrados %.2f °C   después de anfis %.2f °C\n', errMC, errAN);
if errAN > errMC
    fis = fis0;
    fprintf('anfis no mejoró la simulación: se conserva la curva de mínimos cuadrados.\n');
end
qh = @(u) max(evalfis(fis, u), 0);          % un caudal no puede ser negativo

uu = [0 5 9 10 11 12 13 14 15 16 18 20 25 30 40 60 100]';
fprintf('\n   FV_03 [%%]   qh [%%/min]\n');
fprintf('   %7.0f   %9.1f\n', [uu, qh(uu)]');

%% 5. Validación en simulación libre: solo se le da la temperatura inicial
% El error se compara con cuánto se movió la temperatura en ese ensayo.
fprintf('\n%-36s %-14s %10s %16s\n', 'Ensayo', 'Uso', 'error [°C]', 'TT_01 medida [°C]');
grupos = {Pe, 'entrenamiento'; Pv, 'validación'; Po, 'no usado'};
for i = 1:size(grupos, 1)
    for P = grupos{i, 1}
        e = rmse_libre(P, par, qh);
        fprintf('%-36s %-14s %10.2f %9.1f a %4.1f\n', extractBefore(P.nombre + blanks(36), 37), ...
            grupos{i, 2}, e, min(P.T), max(P.T));
    end
end

%% 6. Figura
figure('Position', [50 50 1400 800]);
tiledlayout(2, 3);
nexttile;
ug = (0:0.5:100)';
plot(ug, qh(ug), 'b', 'LineWidth', 2); hold on
plot(centros, mejor.q, 'ko'); grid on; xlim([0 60]);
xline(11, 'k:', 'bajo 11 % no calienta', 'LabelVerticalAlignment', 'middle');
legend('qh: curva final', 'constantes de las reglas', 'Location', 'southeast');
xlabel('FV\_03 [%]'); ylabel('caudal caliente equivalente [%/min]');
title(sprintf('Curva de FV\\_03   (Th = %.0f °C, Tc = %.1f °C)', par.Th, par.Tc));
elige   = @(P, nm) P(arrayfun(@(p) p.nombre == nm, P));
mostrar = {elige(Pe, "E09"), 'entrenamiento'; elige(Pe, "E04A"), 'entrenamiento'
           Pv(2), 'validación'; elige(Pv, "E07A"), 'validación'; elige(Po, "abierto_7_10"), 'otro día'};
for i = 1:size(mostrar, 1)
    P = mostrar{i, 1};
    [e, Tm] = rmse_libre(P, par, qh);
    t = (0:numel(P.T) - 1)' * Ts / 60;
    nexttile;
    plot(t, P.T, 'k', t, Tm, 'r'); grid on
    xlabel('min'); ylabel('TT\_01 [°C]');
    title(sprintf('%s (%s)   error %.1f °C', strtrim(extractBefore(P.nombre + blanks(14), 15)), ...
        mostrar{i, 2}, e), 'Interpreter', 'none');
    if i == 1, legend('medido', 'modelo, simulación libre', 'Location', 'south'); end
end

%% 7. Guardar
modelos = fullfile(aqui, '..', 'Modelos');
writeFIS(fis, fullfile(modelos, 'anfis_temp_caliente'));
save(fullfile(modelos, 'anfis_temperatura.mat'), 'fis', 'par');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'modelo_temperatura.png'), 'Resolution', 110);


%% ---------- funciones locales ----------
function W = normalizar(W)
W = W ./ sum(W, 2);
end

function P = cargar(E, nombres, lista, Ts, g)
% Recorta cada ensayo y lo promedia en bloques de Ts.
for i = size(lista, 1):-1:1
    e = E(nombres == lista{i, 1});
    d = e.datos(e.t >= lista{i, 2}, :);
    m = round(Ts / e.Ts);
    n = floor(height(d) / m) * m;
    bloque = @(x) mean(reshape(x(1:n), m, []), 1)';
    P(i).nombre = lista{i, 1};
    P(i).T  = bloque(d.TT_01);
    P(i).u3 = bloque(d.FV_03);
    P(i).G  = g(bloque(d.FV_01), bloque(d.FV_04));   % agua fría que entra [%/min]
    P(i).h  = max(bloque(d.LT_01), 0);         % el LT_01 marca negativo con el estanque vacío
end
end

function [A, y] = ecuaciones(P, par, pert)
% Balance escrito como A*[q; ka] = y, lineal en lo que falta conocer:
%   V*dT/dt - G*(Tc - T) = sum_j q_j*w_j(FV_03)*(Th - T) + ka*(Tc - T)
A = [];  y = [];
for i = 1:numel(P)
    k  = (par.d + 1 : numel(P(i).T))';
    T1 = P(i).T(k - 1);
    V  = P(i).h(k - 1) + par.h0;
    dT = (P(i).T(k) - T1) / (par.Ts / 60);                          % °C por minuto
    A  = [A; pert(P(i).u3(k - par.d)) .* (par.Th - T1), par.Tc - T1];   %#ok<AGROW>
    y  = [y; V .* dT - P(i).G(k - 1) .* (par.Tc - T1)];                 %#ok<AGROW>
end
end

function [X, y] = datos_qh(P, par)
% Caudal caliente que explica cada muestra, despejado del balance.
X = [];  y = [];
for i = 1:numel(P)
    k  = (par.d + 1 : numel(P(i).T))';
    T1 = P(i).T(k - 1);
    V  = P(i).h(k - 1) + par.h0;
    dT = (P(i).T(k) - T1) / (par.Ts / 60);
    X  = [X; P(i).u3(k - par.d)];                                                        %#ok<AGROW>
    y  = [y; (V .* dT - (P(i).G(k - 1) + par.ka) .* (par.Tc - T1)) ./ (par.Th - T1)];    %#ok<AGROW>
end
end

function [err, Tm] = rmse_libre(P, par, qh)
% Simulación libre: parte de la temperatura medida y después usa solo la suya.
n  = numel(P.T);
Q  = qh(P.u3);
Tm = P.T;
for k = par.d + 1 : n
    T1    = Tm(k - 1);
    Tm(k) = T1 + (par.Ts / 60) * ((P.G(k - 1) + par.ka) * (par.Tc - T1) ...
            + Q(k - par.d) * (par.Th - T1)) / (P.h(k - 1) + par.h0);
end
k   = par.d + 1 : n;
err = sqrt(mean((P.T(k) - Tm(k)).^2));
end
