% VER_EFECTO_FV04  ¿Qué hace FV_04 en la planta?
%
% En los ensayos E06, E06A, E06B y E06C (12/10) se movió FV_04 en escalones
% con todo lo demás fijo: FV_02 = 20 %, FV_03 = 14 % y el nivel controlado.
% Si el nivel y el flujo de salida no cambian, lo que entra tampoco cambia.
% Entonces, si FV_01 tiene que abrir más cuando sube FV_04, es porque FV_04
% le quita agua a FV_01.
%
% Ejecutar antes paso1_importar_datos.

clear; clc; close all
aqui = fileparts(mfilename('fullpath'));
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');

%% 1. Punto de equilibrio en cada escalón de FV_04
fprintf('%-6s %6s %8s %8s %8s %8s\n', 'Ensayo', 'FV_04', 'FV_01', 'LT_01', 'FT_01', 'TT_01');
P = [];                                   % [FV_04  FV_01  TT_01  número de ensayo]
lista = ["E06" "E06A" "E06B" "E06C"];
for i = 1:numel(lista)
    e = E(nombres == lista(i));  d = e.datos;
    c = [1; find(abs(diff(d.FV_04)) > 0.5) + 1; height(d) + 1];      % inicio de cada escalón
    for j = 1:numel(c) - 1
        k = round((c(j) + c(j+1)) / 2) : c(j+1) - 1;                 % segunda mitad del escalón
        if numel(k) * e.Ts < 60, continue, end
        P(end+1, :) = [d.FV_04(k(1)) mean(d.FV_01(k)) mean(d.TT_01(k)) i];   %#ok<SAGROW>
        fprintf('%-6s %6.0f %8.2f %8.1f %8.1f %8.2f\n', lista(i), d.FV_04(k(1)), mean(d.FV_01(k)), ...
            mean(d.LT_01(k)), mean(d.FT_01(k)), mean(d.TT_01(k)));
    end
end

% Días anteriores, también con FV_02 = 20 % y el nivel controlado
otros = ["Ensayo 00 nivel 50 y temp 30°" "Ensayo 00 nivel 50 y temp 15°" "E04A" "E05A" "E05B"];
Q = [];
for nm = otros
    d = E(nombres == nm).datos;  k = round(height(d) / 3) : height(d);
    Q(end+1, :) = [mean(d.FV_04(k)) mean(d.FV_01(k))];              %#ok<SAGROW>
end

p = polyfit([P(:,1); Q(:,1)], [P(:,2); Q(:,2)], 2);
fprintf('\nFV_01 que sostiene el mismo nivel, según FV_04:\n');
for v = [0 10 20 30 40 50 80]
    fprintf('   FV_04 = %2d %%  ->  FV_01 = %.1f %%\n', v, polyval(p, v));
end
k20 = P(:,1) == 20 & P(:,4) ~= 3;   k80 = P(:,1) == 80 & P(:,4) ~= 3;       % sin E06B (ver nota abajo)
fprintf('\nTemperatura media con FV_04 = 20 %%: %.2f °C;  con FV_04 = 80 %%: %.2f °C\n', ...
    mean(P(k20, 3)), mean(P(k80, 3)));

%% 2. Figura
a = E(nombres == "E06A");  d = a.datos;  t = a.t / 60;
figure('Position', [50 50 1300 800]);
tiledlayout(2, 2);
nexttile;
plot(t, d.FV_04, 'c', t, movmean(d.FV_01, 40), 'b', 'LineWidth', 1.2); grid on
legend('FV\_04 (escalones a mano)', 'FV\_01 (la mueve el controlador de nivel)', 'Location', 'northwest');
xlabel('min'); ylabel('apertura [%]'); title('E06A: al subir FV\_04, FV\_01 tiene que abrir más');
nexttile;
plot(t, d.LT_01, 'k', t, d.FT_01, 'g'); grid on; ylim([30 60]);
legend('LT\_01', 'FT\_01'); xlabel('min'); title('E06A: el nivel y el flujo de salida no cambian');
nexttile;
plot(P(:,1), P(:,2), 'bo', 'MarkerFaceColor', 'b'); hold on
plot(Q(:,1), Q(:,2), 'rs', 'MarkerFaceColor', 'r');
v = 0:80;  plot(v, polyval(p, v), 'k--'); grid on
legend('escalones del 12/10 (E06...)', 'ensayos del 10 y 11/10', 'tendencia', 'Location', 'northwest');
xlabel('FV\_04 [%]'); ylabel('FV\_01 de equilibrio [%]');
title('FV\_01 necesaria para sostener el nivel (FV\_02 = 20 %)');
ax = nexttile;
yyaxis left;  plot(t, d.TT_01, 'r'); ylim([24 29]); ylabel('TT\_01 [°C]');
yyaxis right; plot(t, d.FV_04, 'c'); ylim([0 100]); ylabel('FV\_04 [%]'); grid on
ax.YAxis(1).Color = 'r';  ax.YAxis(2).Color = [0 0.6 0.6];
xlabel('min'); title('E06A: la temperatura casi no cambia con FV\_04');

exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'efecto_fv04.png'), 'Resolution', 110);

% Nota: en E06B la temperatura bajó 4 °C en los primeros 10 min y no volvió
% al regresar FV_04 a 20 %, así que ese cambio no se puede atribuir a FV_04.
