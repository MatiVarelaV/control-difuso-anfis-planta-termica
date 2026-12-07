% PASO 5 - Feedforward (FF) calculado desde los modelos de nivel y temperatura
%
% FF de nivel: la apertura de FV_01 que hace entrar lo mismo que sale.
%       g(FV_01) / (1 + c4*FV_04) = kq * FT_01
%       FV_01_ff = g^-1( kq * FT_01 * (1 + c4*FV_04) )
%
% FF de temperatura: la apertura de FV_03 que sostiene la consigna SP_t con el
% agua fría que está entrando. Sale de anular el balance del paso 4:
%       (fria + ka)*(Tc - SP_t) + qh*(Th - SP_t) = 0,   fria = g(FV_01)/(1 + c4*FV_04)
%       qh_nec = (fria + ka) * (SP_t - Tc) / (Th - SP_t)   ->   FV_03_ff = qh^-1( qh_nec )
%
% Las inversas se guardan como tablas, que es como se programan en el PLC.
% Las tablas de este script se imprimen para FV_04 = 30 %, la condición de trabajo.
% Ejecutar antes los pasos 1, 3 y 4.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');
N = load(fullfile(aqui, '..', 'Modelos', 'anfis_nivel.mat'));
T = load(fullfile(aqui, '..', 'Modelos', 'anfis_temperatura.mat'));
g  = @(u) max(evalfis(N.fis, u), 0);        % lo que entra por FV_01 con la chaqueta cerrada
qh = @(u) max(evalfis(T.fis, u), 0);        % caudal caliente equivalente
kq = N.kq;  c4 = N.c4;  par = T.par;
FV04 = 30;                                  % condición de trabajo [%]

%% 1. Tablas: las curvas de las válvulas y sus inversas
u = (0:0.25:100)';
ff.u    = u;                 % apertura [%]
ff.g    = g(u);              % curva de FV_01 (chaqueta cerrada)
ff.qh   = cummax(qh(u));     % curva de FV_03 (se fuerza a no decrecer para poder invertirla)
ff.kq   = kq;  ff.c4 = c4;  ff.ka = par.ka;  ff.Tc = par.Tc;  ff.Th = par.Th;

% inversa de g: entrada requerida [%/min] -> FV_01.  Para entrada 0 se deja la
% válvula en el borde de su banda muerta (la última apertura con g = 0).
i0 = find(ff.g > 0, 1) - 1;
[ff.inv_g_q, k]  = unique(ff.g(i0:end));
ff.inv_g_u       = u(i0 - 1 + k);
% inversa de qh: caudal caliente requerido -> FV_03 (hasta el máximo de la curva)
[ff.inv_qh_q, k] = unique(ff.qh);
ff.inv_qh_u      = u(k);

fria     = @(FV01, FV04)      g(FV01) ./ (1 + c4 * FV04);
ff_nivel = @(FT, FV04)        interp1(ff.inv_g_q, ff.inv_g_u, min(kq * FT .* (1 + c4 * FV04), ff.inv_g_q(end)));
qh_nec   = @(SPt, FV01, FV04) (fria(FV01, FV04) + ff.ka) .* (SPt - ff.Tc) ./ (ff.Th - SPt);
ff_temp  = @(SPt, FV01, FV04) interp1(ff.inv_qh_q, ff.inv_qh_u, ...
                                      min(max(qh_nec(SPt, FV01, FV04), 0), ff.inv_qh_q(end)));

%% 2. Tablas para el informe
fprintf('FF de nivel:  FV_01_ff [%%]\n   FT_01    FV_04 = 0    FV_04 = %d\n', FV04);
FT = (0:10:90)';
fprintf('   %5.0f   %10.1f   %10.1f\n', [FT, ff_nivel(FT, 0), ff_nivel(FT, FV04)]');
fprintf('Con FV_04 = %d %% y FV_01 al máximo se puede sostener hasta FT_01 = %.0f\n', ...
    FV04, ff.inv_g_q(end) / (1 + c4 * FV04) / kq);

fprintf('\nFF de temperatura con FV_04 = %d %%: FV_03_ff [%%]   (max = pide más de lo que da la válvula)\n   SP_t \\ FV_01', FV04);
FV01 = [18 20 22 25 30 35 40];  SP = [20 22 25 28 30 32]';
fprintf('%7d', FV01);  fprintf('\n');
for i = 1:numel(SP)
    fprintf('   %4d °C      ', SP(i));
    for j = 1:numel(FV01)
        if qh_nec(SP(i), FV01(j), FV04) > ff.inv_qh_q(end)
            fprintf('    max');
        else
            fprintf('%7.1f', ff_temp(SP(i), FV01(j), FV04));
        end
    end
    fprintf('\n');
end
u1 = ff_nivel(44.3, FV04);                  % FV_01 de equilibrio con FV_02 = 20 %
fm = fria(u1, FV04);
fprintf('\nCon FV_02 = 20 %% y FV_04 = %d %%: FV_01 de equilibrio = %.1f %%, temperatura máxima alcanzable = %.1f °C\n', ...
    FV04, u1, ((fm + ff.ka) * ff.Tc + ff.qh(end) * ff.Th) / (fm + ff.ka + ff.qh(end)));

fprintf('\nCuánto debe abrir FV_03 por cada 1 %% que abre FV_01 (cerca de FV_01 = %.0f %%):\n', u1);
for sp = [22 25 28 30]
    fprintf('   SP_t = %d °C:  %.2f\n', sp, (ff_temp(sp, u1 + 2, FV04) - ff_temp(sp, u1 - 2, FV04)) / 4);
end

%% 3. Comprobación: ¿FV_03 mueve el nivel?  (define si el FF de nivel la lleva)
% Se toma lo que el modelo de nivel no explica y se ve si depende de FV_03.
res = [];  u3 = [];
for nm = ["E04A" "E02B" "E03" "E05B" "abierto_7_10"]
    B   = bloques(E(nombres == nm), 5);
    res = [res; diff(B.LT_01) / 5 * 60 - (fria(B.FV_01(1:end-1), B.FV_04(1:end-1)) - kq * B.FT_01(1:end-1))];   %#ok<AGROW>
    u3  = [u3; B.FV_03(1:end-1)];                                                                              %#ok<AGROW>
end
c = [u3, ones(size(u3))] \ res;
fprintf('\nEfecto de FV_03 sobre el nivel: %+.3f %%/min por cada 1 %% (FV_01 mueve unos 3).\n', c(1));

%% 4. Comparación con lo que hizo el controlador real en la planta
% Nivel: en lazo cerrado FV_01 terminó donde el nivel se equilibra. El FF, que
% solo mira FT_01 y FV_04, debería caer cerca.
figure('Position', [50 50 1400 800]);
tiledlayout(2, 3);
casos = {"E03", [], 'E03 (FV\_04 = 30 %, cambia FV\_02)'
         "escalon flujo 5 en 5%,FV04=30", 30, 'Escalera de FV\_02 (FV\_04 = 30 %)'
         "E06A", [], 'E06A (cambia FV\_04: 20-50-80 %)'};
for i = 1:size(casos, 1)
    B = bloques(E(nombres == casos{i, 1}), 5);
    if ~ismember('FV_04', B.Properties.VariableNames), B.FV_04 = repmat(casos{i, 2}, height(B), 1); end
    t = (0:height(B) - 1)' * 5 / 60;
    f = ff_nivel(B.FT_01, B.FV_04);
    nexttile;
    plot(t, B.FV_01, 'k', t, f, 'b', 'LineWidth', 1); grid on
    xlabel('min'); ylabel('FV\_01 [%]');
    if i == 1, legend('lo que puso el controlador real', 'FF de nivel', 'Location', 'south'); end
    title(sprintf('%s   dif. media %.1f %%', casos{i, 3}, mean(abs(B.FV_01 - f))));
end

% Temperatura: promedio de cada ensayo en lazo cerrado. Con la temperatura, la
% FV_01 y la FV_04 medias, ¿qué FV_03 pediría el FF y cuál usó el controlador?
lista = ["E05B" "E02B" "E03" "Ensayo 02A 46.30 - 27.78 - 46.30 - 64.81 - 46.30 - 27.78 %" ...
         "Nivel 80 temperatura 25" "Ensayo 00 nivel 50 y temp 30°" "Ensayo 00 nivel 80 y temp 30°" "E06" "E06A" "E06C"];
fprintf('\n%-30s %7s %7s %7s %11s %10s\n', 'Ensayo (promedios)', 'TT_01', 'FV_01', 'FV_04', 'FV_03 real', 'FV_03 FF');
real = [];  pred = [];
for nm = lista
    B = bloques(E(nombres == nm), 5);
    B = B(round(height(B) / 3):end, :);                 % se descarta el primer tercio (arranque)
    real(end+1) = mean(B.FV_03);                                                         %#ok<SAGROW>
    pred(end+1) = ff_temp(mean(B.TT_01), mean(B.FV_01), mean(B.FV_04));                  %#ok<SAGROW>
    fprintf('%-30s %7.1f %7.1f %7.0f %11.1f %10.1f\n', extractBefore(nm + blanks(30), 31), ...
        mean(B.TT_01), mean(B.FV_01), mean(B.FV_04), real(end), pred(end));
end
nexttile;
plot(real, pred, 'o', 'MarkerFaceColor', 'b'); hold on; plot([5 35], [5 35], 'k--'); grid on; axis([5 35 5 35]);
xlabel('FV\_03 media que usó el controlador real [%]'); ylabel('FV\_03 que pide el FF [%]');
title('FF de temperatura contra la planta');
nexttile;
ft = (0:1:92)';
plot(ft, ff_nivel(ft, 0), ft, ff_nivel(ft, FV04), ft, ff_nivel(ft, 80), 'LineWidth', 1.5); grid on
legend('FV\_04 = 0 %', sprintf('FV\\_04 = %d %%', FV04), 'FV\_04 = 80 %', 'Location', 'northwest');
xlabel('FT\_01'); ylabel('FV\_01\_ff [%]'); title('FF de nivel');
nexttile;
uu = (16:0.5:45)';
plot(uu, ff_temp(22, uu, FV04), uu, ff_temp(25, uu, FV04), uu, ff_temp(28, uu, FV04), uu, ff_temp(30, uu, FV04), 'LineWidth', 1.5); grid on
legend('SP\_t = 22 °C', '25 °C', '28 °C', '30 °C', 'Location', 'northwest');
xlabel('FV\_01 [%]'); ylabel('FV\_03\_ff [%]'); title(sprintf('FF de temperatura (FV\\_04 = %d %%)', FV04));

%% 5. Guardar
save(fullfile(aqui, '..', 'Modelos', 'ff.mat'), 'ff');
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'feedforward.png'), 'Resolution', 110);


%% ---------- función local ----------
function B = bloques(e, Ts)
% Promedia el ensayo en bloques de Ts segundos; FT_01 = 0 con la descarga cerrada.
d = e.datos;
if ismember('FT_01', d.Properties.VariableNames)
    d.FT_01(d.FV_02 < 5) = 0;
end
m = round(Ts / e.Ts);
n = floor(height(d) / m) * m;
B = varfun(@(x) mean(reshape(x(1:n), m, []), 1)', d);
B.Properties.VariableNames = d.Properties.VariableNames;
end
