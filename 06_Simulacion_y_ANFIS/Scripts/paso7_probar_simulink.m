% PASO 7 - Prueba de los modelos de Simulink
%
% A) planta_anfis.slx recibe las válvulas de un ensayo real y se compara lo
%    que entrega con lo que midió la planta (solo se le dan los valores iniciales).
% B) lazo_ff.slx se simula con y sin FF ante un cambio de FV_02 (20 -> 40 -> 20 %),
%    con FV_04 fija en 30 %, que es la condición de trabajo.
%
% Ejecutar antes los pasos 1 a 6.

clear; clc; close all
aqui    = fileparts(mfilename('fullpath'));
modelos = fullfile(aqui, '..', 'Modelos');
addpath(modelos);
load(fullfile(aqui, '..', 'Datos', 'ensayos.mat'), 'E', 'nombres');
cargar_modelos;                                   % fis_*, kq, ff, ... al workspace

%% ===== A) La planta de Simulink frente a ensayos reales =====
ensayos = ["E05B" "E03" "E06A"];      % cambia el nivel / cambia FV_02 / cambia FV_04
figure('Position', [50 50 1400 800]);
tiledlayout(3, numel(ensayos), 'TileIndexing', 'columnmajor');
for nm = ensayos
    e = E(nombres == nm);
    d = e.datos;
    U = [d.FV_01 d.FV_02 d.FV_03 d.FV_04];

    in = Simulink.SimulationInput('planta_anfis');
    in = in.setExternalInput([e.t U]);
    in = in.setModelParameter('StopTime', num2str(e.t(end)));
    in = in.setVariable('LT0', d.LT_01(1));     in = in.setVariable('FT0', d.FT_01(1));
    in = in.setVariable('TT0', d.TT_01(1));
    in = in.setVariable('FV02_0', d.FV_02(1));  in = in.setVariable('FV03_0', d.FV_03(1));
    tic;  out = sim(in);  dur = toc;
    t = out.tout / 60;   y = out.yout;           % columnas: LT_01  FT_01  TT_01
    fprintf('%s: %.0f s de planta simulados en %.1f s\n', nm, e.t(end), dur);

    medido = {d.LT_01, d.FT_01, d.TT_01};
    nombre = {'LT\_01 [%]', 'FT\_01', 'TT\_01 [°C]'};
    for i = 1:3
        nexttile;
        plot(e.t / 60, medido{i}, 'k', t, y(:, i), 'r'); grid on; ylabel(nombre{i});
        if i == 2, ylim([0 100]); end
        if i == 1, title(sprintf('%s: planta real y planta de Simulink', nm)); end
        if i == 1 && nm == ensayos(1), legend('medido', 'Simulink', 'Location', 'best'); end
        if i == 3, xlabel('min'); end
    end
end
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'simulink_planta.png'), 'Resolution', 110);

%% ===== B) Lazo cerrado con y sin FF =====
SPn = 50;  SPt = 25;  FV02_ini = 20;  FV04 = 30;
quita = 1 + c4 * FV04;                          % lo que la chaqueta le resta al agua de FV_01
inv_g  = @(q) interp1(ff.inv_g_q, ff.inv_g_u, min(q, ff.inv_g_q(end)));
curva  = @(u) interp1(ff.u, ff.g, u);
inv_qh = @(q) interp1(ff.inv_qh_q, ff.inv_qh_u, min(max(q, 0), ff.inv_qh_q(end)));

FT_ini = 30;                                    % caudal de régimen con FV_02 = 20 %
for it = 1:300, FT_ini = evalfis(fis_flujo, [FT_ini FV02_ini]); end

casos = struct('nombre', {'sin FF', 'con FF', 'sin FF', 'con FF'}, ...
               'usar_ff', {0, 1, 0, 1}, 'desajuste', {1, 1, 0.85, 0.85});
for i = 1:numel(casos)
    c = casos(i);
    % Punto de partida en equilibrio, para que lo único que pase sea el cambio de FV_02
    u1  = inv_g(kq * FT_ini * quita / c.desajuste);         % FV_01 que equilibra la planta
    u3  = inv_qh((kq * FT_ini + ka) * (SPt - Tc) / (Th - SPt));
    ff1 = inv_g(kq * FT_ini * quita);                       % lo que entrega cada FF
    ff3 = inv_qh((curva(u1) / quita + ka) * (SPt - Tc) / (Th - SPt));

    in = Simulink.SimulationInput('lazo_ff');
    in = in.setVariable('FV04', FV04);
    in = in.setVariable('usar_ff', c.usar_ff);   in = in.setVariable('desajuste_g', c.desajuste);
    in = in.setVariable('LT0', SPn);   in = in.setVariable('TT0', SPt);   in = in.setVariable('FT0', FT_ini);
    in = in.setVariable('FV02_0', FV02_ini);     in = in.setVariable('FV03_0', u3);
    in = in.setVariable('bL0', u1 - c.usar_ff * ff1);       % el integrador parte con lo que falta
    in = in.setVariable('bT0', u3 - c.usar_ff * ff3);
    out = sim(in);
    casos(i).t = out.tout / 60;
    casos(i).s = out.sal;            % [LT FT TT FV_01 FV_02 FV_03 SP_n SP_t]
end

fprintf('\n%-34s %-8s %16s %18s\n', 'Planta', 'Control', 'desvío máx. LT [%]', 'desvío máx. TT [°C]');
planta = {'igual al modelo', 'igual al modelo', 'con 15 % menos de entrada', 'con 15 % menos de entrada'};
for i = 1:numel(casos)
    s = casos(i).s;
    fprintf('%-34s %-8s %16.2f %18.2f\n', planta{i}, casos(i).nombre, ...
        max(abs(s(:, 1) - s(:, 7))), max(abs(s(:, 3) - s(:, 8))));
end

figure('Position', [50 50 1400 800]);
tiledlayout(3, 2, 'TileIndexing', 'columnmajor');
titulos = {'Planta igual al modelo', 'Planta con 15 % menos de entrada por FV\_01'};
for p = 1:2
    a = casos(2*p - 1);  b = casos(2*p);          % sin FF y con FF
    nexttile;  plot(a.t, a.s(:, 1), 'k', b.t, b.s(:, 1), 'b', a.t, a.s(:, 7), 'k:'); grid on
    ylabel('LT\_01 [%]'); title(titulos{p}); legend('sin FF', 'con FF', 'consigna', 'Location', 'best');
    nexttile;  plot(a.t, a.s(:, 3), 'k', b.t, b.s(:, 3), 'b', a.t, a.s(:, 8), 'k:'); grid on
    ylabel('TT\_01 [°C]');
    nexttile;  plot(a.t, a.s(:, 4), 'k', b.t, b.s(:, 4), 'b', a.t, a.s(:, 6), 'k--', b.t, b.s(:, 6), 'b--', ...
        a.t, a.s(:, 5), 'g:'); grid on
    ylabel('válvulas [%]'); xlabel('min');
    legend('FV\_01 sin FF', 'FV\_01 con FF', 'FV\_03 sin FF', 'FV\_03 con FF', 'FV\_02', 'Location', 'best');
end
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'simulink_ff.png'), 'Resolution', 110);
