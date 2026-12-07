% VER_ENTRENAMIENTO_FLUJO  Muestra qué hizo ANFIS al entrenar el modelo de flujo.
%
% Ejecuta el paso 2 completo y después dibuja:
%   1) el error en cada época, con los datos de entrenamiento y los de validación
%   2) las funciones de pertenencia de FV_02 antes y después de entrenar
% y escribe las reglas y cuánto se movió cada función de pertenencia.

paso2_modelo_flujo        % deja en el workspace: fis0 (inicial), fis (entrenado), errEnt, errVal

% "Época 0": el FIS inicial tiene los consecuentes en cero, así que predice 0
e0  = sqrt(mean((yt - evalfis(fis0, Xt)).^2));
e0v = sqrt(mean((yv - evalfis(fis0, Xv)).^2));

figure('Position', [80 80 1100 780]);
subplot(3, 1, 1);
semilogy(0:numel(errEnt), [e0; errEnt], 'o-', 0:numel(errVal), [e0v; errVal], 's-'); grid on
xlabel('época (0 = antes de entrenar)'); ylabel('error a un paso (RMSE)');
legend('datos de entrenamiento', 'datos de validación');
title('Error por época: la primera, con mínimos cuadrados, hace casi todo el trabajo');

subplot(3, 1, 2);
plotmf(fis0, 'input', 2);
title('Funciones de pertenencia de FV\_02 ANTES de entrenar (puestas a mano)');

subplot(3, 1, 3);
despues = fis;  despues.Inputs(2).Range = [0 100];     % mismo eje que arriba
plotmf(despues, 'input', 2);
title('DESPUÉS de entrenar');

fprintf('\nReglas del modelo entrenado:\n');
disp(showrule(fis));

fprintf('\nFunciones de pertenencia de FV_02:   centro antes -> después     ancho antes -> después\n');
for j = 1:numel(fis.Inputs(2).MembershipFunctions)
    a = fis0.Inputs(2).MembershipFunctions(j).Parameters;      % [ancho centro]
    b = fis.Inputs(2).MembershipFunctions(j).Parameters;
    fprintf('   A%d:   %14.1f -> %5.1f %19.1f -> %5.1f\n', j, a(2), b(2), a(1), b(1));
end
fprintf('\nError: %.1f antes de entrenar, %.3f tras la época 1, %.3f tras la época %d.\n', ...
    e0, errEnt(1), errEnt(end), numel(errEnt));

aqui = fileparts(mfilename('fullpath'));
exportgraphics(gcf, fullfile(aqui, '..', '..', '08_Resultados', 'entrenamiento_flujo.png'), 'Resolution', 110);
