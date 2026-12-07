% PASO 2 - Modelo ANFIS del flujo:   FT_01(k) = f( FT_01(k-1), FV_02(k-d) )
%
% Entrena con la escalera de 5 en 5 % y valida en simulación libre con otros
% dos ensayos. Ejecutar antes paso1_importar_datos.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');

%% 1. Ensayos: uno para entrenar y otros distintos para validar
ent  = E(nombres == "escalon flujo 5 en 5%,FV04=30");            % escalera 10-90-10 %
val  = E(nombres == "Prueba flujo subidas grandes, FV 04 30%");  % saltos de 20 %
otro = E(nombres == "abierto_7_10");                             % otro día, lazo abierto

% En abierto_7_10 la descarga parte cerrada: con FV_02 = 0 el FT_01 marca
% ~15 aunque no hay caudal (el nivel no baja). Se usa desde el minuto 2.
otro.datos = otro.datos(otro.t >= 120, :);

%% 2. Regresores
Ts = ent.Ts;     % 0,1 s en los tres ensayos
d  = 7;          % retardo: FT_01 reacciona ~0,7 s después de mover FV_02
[Xt, yt] = regresores(ent,  d);
[Xv, yv] = regresores(val,  d);
[Xo, yo] = regresores(otro, d);

%% 3. FIS inicial: las reglas van sobre la apertura, que es donde está la no linealidad
nmf     = 5;
centros = linspace(10, 90, nmf);
ancho   = (centros(2) - centros(1)) / 2;

fis0 = sugfis('Name', 'flujo');
fis0 = addInput(fis0, [0 100], 'Name', 'FT_km1');
fis0 = addMF(fis0, 'FT_km1', 'gaussmf', [1000 50], 'Name', 'todo');   % una sola MF muy ancha:
fis0 = addInput(fis0, [0 100], 'Name', 'FV02_kmd');                   % FT(k-1) solo va al consecuente
for j = 1:nmf
    fis0 = addMF(fis0, 'FV02_kmd', 'gaussmf', [ancho centros(j)], 'Name', sprintf('A%d', j));
end
fis0 = addOutput(fis0, [0 100], 'Name', 'FT_k');
for j = 1:nmf
    fis0 = addMF(fis0, 'FT_k', 'linear', [0 0 0], 'Name', sprintf('f%d', j));
end
%                 MF_FT   MF_FV02   salida    peso  AND
fis0 = addRule(fis0, [ones(nmf,1) (1:nmf)' (1:nmf)' ones(nmf,1) ones(nmf,1)]);

%% 4. Entrenamiento híbrido (mínimos cuadrados + gradiente)
opc = anfisOptions('InitialFIS', fis0, 'EpochNumber', 60, 'ValidationData', [Xv yv]);
[~, errEnt, ~, fis, errVal] = anfis([Xt yt], opc);   % fis = el de menor error de validación

%% 5. Validación en simulación libre: el modelo usa su propia salida anterior
yhv = simulacion_libre(fis, Xv, yv(1));
yho = simulacion_libre(fis, Xo, yo(1));
fit = @(y, yh) 100 * (1 - norm(y - yh) / norm(y - mean(y)));

% referencia: un único modelo lineal ARX con los mismos regresores
th  = [Xt ones(size(yt))] \ yt;
yl  = zeros(size(yv));  yl(1) = yv(1);
for k = 2:numel(yv)
    yl(k) = th(1) * yl(k-1) + th(2) * Xv(k,2) + th(3);
end

fprintf('\nRMSE a un paso:   entrenamiento %.2f   validación %.2f\n', errEnt(end), min(errVal));
fprintf('Ajuste en simulación libre:  validación %.1f %%   otro día %.1f %%   (ARX lineal: %.1f %%)\n', ...
    fit(yv, yhv), fit(yo, yho), fit(yv, yl));

%% 6. Parámetros de cada regla:  FT(k) = a1*FT(k-1) + a2*FV02(k-d) + a0
fprintf('\n%5s %8s %8s %8s %8s %8s %10s %8s\n', 'Regla', 'centro', 'sigma', 'a1', 'a2', 'a0', 'K=a2/(1-a1)', 'tau[s]');
for j = 1:nmf
    mf = fis.Inputs(2).MembershipFunctions(j).Parameters;      % [sigma centro]
    p  = fis.Outputs.MembershipFunctions(j).Parameters;        % [a1 a2 a0]  (constante al final)
    fprintf('%5d %8.1f %8.1f %8.3f %8.3f %8.2f %10.2f %8.2f\n', ...
        j, mf(2), mf(1), p(1), p(2), p(3), p(2) / (1 - p(1)), -Ts / log(p(1)));
end

%% 7. Curva estática del modelo frente a la medida
uu = (10:2.5:90)';
qq = zeros(size(uu));
for i = 1:numel(uu)
    q = 50;
    for it = 1:300, q = evalfis(fis, [q uu(i)]); end     % se deja llegar al régimen permanente
    qq(i) = q;
end
[um, qm] = curva_medida(ent);

figure('Position', [50 50 1300 800]);
tiledlayout(2, 2);
nexttile([1 2]);
tv = (0:numel(yv) - 1)' * Ts;
plot(tv, yv, tv, yhv, tv, yl, ':'); grid on
legend('FT\_01 medido', 'ANFIS (simulación libre)', 'ARX lineal', 'Location', 'northeast');
title(sprintf('Validación: %s  -  ajuste ANFIS %.1f %%', val.nombre, fit(yv, yhv)));
xlabel('s'); ylabel('FT\_01');
nexttile;
to = (0:numel(yo) - 1)' * Ts / 60;
plot(to, yo, to, yho); grid on
legend('medido', 'ANFIS', 'Location', 'northeast');
title(sprintf('Otro día (7/10, lazo abierto)  -  ajuste %.1f %%', fit(yo, yho)));
xlabel('min'); ylabel('FT\_01');
nexttile;
plot(uu, qq, '-', um, qm, 'o'); grid on
legend('modelo ANFIS', 'medido (escalera)', 'Location', 'southeast');
title('Curva estática de la descarga'); xlabel('FV\_02 [%]'); ylabel('FT\_01');

%% 8. Guardar el modelo y la figura
modelos = fullfile(aqui, '..', 'Modelos');
if ~isfolder(modelos), mkdir(modelos); end
writeFIS(fis, fullfile(modelos, 'anfis_flujo'));
save(fullfile(modelos, 'anfis_flujo.mat'), 'fis', 'Ts', 'd');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'modelo_flujo.png'), 'Resolution', 110);


%% ---------- funciones locales ----------
function [X, y] = regresores(e, d)
% X = [FT(k-1)  FV_02(k-d)],  y = FT(k)
u = e.datos.FV_02;
q = e.datos.FT_01;
k = (d + 1 : numel(q))';
X = [q(k-1) u(k-d)];
y = q(k);
end

function yh = simulacion_libre(fis, X, y0)
yh    = zeros(size(X, 1), 1);
yh(1) = y0;
for k = 2:numel(yh)
    yh(k) = evalfis(fis, [yh(k-1) X(k,2)]);
end
end

function [um, qm] = curva_medida(e)
% promedio de FT_01 en los últimos 5 s de cada tramo con FV_02 constante
u      = e.datos.FV_02;
q      = e.datos.FT_01;
cortes = [1; find(abs(diff(u)) > 0.5) + 1; numel(u) + 1];
um = [];  qm = [];
for i = 1:numel(cortes) - 1
    fin = cortes(i+1) - 1;
    if fin - cortes(i) < 8 / e.Ts, continue, end
    um(end+1, 1) = u(fin);                                    %#ok<AGROW>
    qm(end+1, 1) = mean(q(fin - round(5 / e.Ts) : fin));      %#ok<AGROW>
end
end
