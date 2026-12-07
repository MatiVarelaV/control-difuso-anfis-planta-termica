% PASO 6 - Arma en Simulink la planta identificada y un lazo de prueba con FF
%
% Crea dos modelos en ..\Modelos:
%   planta_anfis.slx : solo la planta. Entradas FV_01..FV_04, salidas LT_01, FT_01, TT_01.
%   lazo_ff.slx      : la misma planta + FF de nivel + FF de temperatura + dos PI
%                      "de prueba" en el lugar donde van tus FLC.
%
% OJO: este script crea los modelos DESDE CERO cada vez. Si ya les pusiste tu
% FLC, guarda tu versión con otro nombre antes de volver a ejecutarlo.
% Ejecutar antes los pasos 1 a 5.

clear; clc
aqui    = fileparts(mfilename('fullpath'));
modelos = fullfile(aqui, '..', 'Modelos');
load_system('simulink');
load_system('fuzblock');

%% ===== Modelo 1: la planta sola =====
m = nuevo_modelo('planta_anfis');
planta = agregar_planta(m, 'Planta ANFIS', [300 80 480 300]);
ent = {'FV_01', 'FV_02', 'FV_03', 'FV_04'};
for i = 1:4
    B(m, ent{i}, 'built-in/Inport', [100 95 + 55*(i-1) 130 109 + 55*(i-1)], ...
        'SampleTime', 'Ts_planta', 'Interpolate', 'off');
    L(m, [ent{i} '/1'], sprintf('Planta ANFIS/%d', i));
end
sal = {'LT_01', 'FT_01', 'TT_01'};
for i = 1:3
    B(m, sal{i}, 'built-in/Outport', [620 110 + 73*(i-1) 650 124 + 73*(i-1)]);
    L(m, sprintf('Planta ANFIS/%d', i), [sal{i} '/1']);
end
save_system(m, fullfile(modelos, [m '.slx']));
close_system(m);

%% ===== Modelo 2: lazo cerrado de prueba con FF =====
m = nuevo_modelo('lazo_ff');
agregar_planta(m, 'Planta ANFIS', [720 150 900 370]);

% --- Consignas y perturbación (cámbialas a gusto en los bloques)
B(m, 'SP_n', 'built-in/Constant', [40 90 90 120],  'Value', '50');
B(m, 'SP_t', 'built-in/Constant', [40 400 90 430], 'Value', '25');
B(m, 'FV_02 sube',  'built-in/Step', [40 215 70 245], 'Time', '300',  'Before', '20', 'After', '40', 'SampleTime', 'Ts_planta');
B(m, 'FV_02 vuelve', 'built-in/Step', [40 265 70 295], 'Time', '1500', 'Before', '0',  'After', '-20', 'SampleTime', 'Ts_planta');
B(m, 'FV_02', 'built-in/Sum', [120 235 140 275], 'Inputs', '++', 'IconShape', 'rectangular');
B(m, 'FV_04', 'built-in/Constant', [600 335 650 365], 'Value', 'FV04');     % chaqueta fija (30 %)
L(m, 'FV_02 sube/1', 'FV_02/1');   L(m, 'FV_02 vuelve/1', 'FV_02/2');

% --- Lazo de nivel:  FV_01 = sat( FF + corrección del controlador )
B(m, 'e_n', 'built-in/Sum', [150 95 170 115], 'Inputs', '+-');
B(m, sprintf('PI de prueba (nivel)\naqui va tu FLC'), 'simulink/Discrete/Discrete PID Controller', [210 85 290 125], ...
    'Controller', 'PI', 'TimeDomain', 'Discrete-time', 'SampleTime', 'Ts_planta', 'P', 'Kp_n', 'I', 'Ki_n', ...
    'InitialConditionForIntegrator', 'bL0', 'LimitOutput', 'on', 'UpperSaturationLimit', '100', ...
    'LowerSaturationLimit', '-100', 'AntiWindupMode', 'clamping');
agregar_ff_nivel(m, 'FF nivel', [330 10 440 70]);
B(m, 'usar_ff (nivel)', 'built-in/Gain', [470 25 520 55], 'Gain', 'usar_ff');
B(m, 'suma_n', 'built-in/Sum', [545 95 565 115], 'Inputs', '++');
B(m, 'FV_01 0..100', 'built-in/Saturate', [600 90 640 120], 'UpperLimit', '100', 'LowerLimit', '0');
pin = sprintf('PI de prueba (nivel)\naqui va tu FLC');
L(m, 'SP_n/1', 'e_n/1');             L(m, 'e_n/1', [pin '/1']);
L(m, [pin '/1'], 'suma_n/2');        L(m, 'FF nivel/1', 'usar_ff (nivel)/1');
L(m, 'usar_ff (nivel)/1', 'suma_n/1'); L(m, 'suma_n/1', 'FV_01 0..100/1');

% --- Lazo de temperatura:  FV_03 = sat( FF + corrección del controlador )
B(m, 'e_t', 'built-in/Sum', [150 405 170 425], 'Inputs', '+-');
pit = sprintf('PI de prueba (temperatura)\naqui va tu FLC');
B(m, pit, 'simulink/Discrete/Discrete PID Controller', [210 395 290 435], ...
    'Controller', 'PI', 'TimeDomain', 'Discrete-time', 'SampleTime', 'Ts_planta', 'P', 'Kp_t', 'I', 'Ki_t', ...
    'InitialConditionForIntegrator', 'bT0', 'LimitOutput', 'on', 'UpperSaturationLimit', '100', ...
    'LowerSaturationLimit', '-100', 'AntiWindupMode', 'clamping');
agregar_ff_temp(m, 'FF temperatura', [330 455 440 545]);
B(m, 'usar_ff (temp)', 'built-in/Gain', [470 485 520 515], 'Gain', 'usar_ff');
B(m, 'suma_t', 'built-in/Sum', [545 405 565 425], 'Inputs', '++');
B(m, 'FV_03 0..100', 'built-in/Saturate', [600 400 640 430], 'UpperLimit', '100', 'LowerLimit', '0');
L(m, 'SP_t/1', 'e_t/1');             L(m, 'e_t/1', [pit '/1']);
L(m, [pit '/1'], 'suma_t/1');        L(m, 'FF temperatura/1', 'usar_ff (temp)/1');
L(m, 'usar_ff (temp)/1', 'suma_t/2'); L(m, 'suma_t/1', 'FV_03 0..100/1');
L(m, 'SP_t/1', 'FF temperatura/1');
L(m, 'FV_01 0..100/1', 'FF temperatura/2');

% --- Planta
L(m, 'FV_01 0..100/1', 'Planta ANFIS/1');
L(m, 'FV_02/1',        'Planta ANFIS/2');
L(m, 'FV_03 0..100/1', 'Planta ANFIS/3');
L(m, 'FV_04/1',        'Planta ANFIS/4');
L(m, 'Planta ANFIS/1', 'e_n/2');          % LT_01 al controlador de nivel
L(m, 'Planta ANFIS/2', 'FF nivel/1');     % FT_01 al FF de nivel
L(m, 'FV_04/1', 'FF nivel/2');           % FV_04 a los dos FF
L(m, 'FV_04/1', 'FF temperatura/3');
L(m, 'Planta ANFIS/3', 'e_t/2');          % TT_01 al controlador de temperatura

% --- Registro: columnas de "sal" = [LT FT TT FV_01 FV_02 FV_03 SP_n SP_t]
B(m, 'señales', 'built-in/Mux', [980 150 985 370], 'Inputs', '8');
B(m, 'sal', 'built-in/ToWorkspace', [1030 245 1090 275], 'VariableName', 'sal', ...
    'SaveFormat', 'Array', 'SampleTime', 'Ts_planta', 'MaxDataPoints', 'inf');
B(m, 'Ver', 'built-in/Scope', [1030 305 1060 345]);
fuentes = {'Planta ANFIS/1', 'Planta ANFIS/2', 'Planta ANFIS/3', 'FV_01 0..100/1', 'FV_02/1', ...
           'FV_03 0..100/1', 'SP_n/1', 'SP_t/1'};
for i = 1:8
    L(m, fuentes{i}, sprintf('señales/%d', i));
end
L(m, 'señales/1', 'sal/1');   L(m, 'señales/1', 'Ver/1');

set_param(m, 'StopTime', '2700');
save_system(m, fullfile(modelos, [m '.slx']));
close_system(m);
fprintf('Modelos creados en %s:\n   planta_anfis.slx\n   lazo_ff.slx\n', modelos);


%% ================= funciones locales =================
function m = nuevo_modelo(m)
% Modelo discreto de paso fijo que carga sus datos solo (InitFcn).
if bdIsLoaded(m), close_system(m, 0); end
new_system(m);
set_param(m, 'Solver', 'FixedStepDiscrete', 'FixedStep', 'Ts_planta', 'StopTime', '600', ...
    'ReturnWorkspaceOutputs', 'on', 'SaveFormat', 'Array', 'SaveOutput', 'on', 'SaveTime', 'on', ...
    'InitFcn', 'run(fullfile(fileparts(get_param(bdroot, ''FileName'')), ''cargar_modelos.m''));');
end

function b = B(sis, nombre, tipo, pos, varargin)
% Agrega un bloque en la posición pos = [izq arriba der abajo].
b = [sis '/' nombre];
add_block(tipo, b, 'Position', pos, varargin{:});
end

function L(sis, origen, destino)
add_line(sis, origen, destino, 'autorouting', 'smart');
end

function f = difuso(sis, nombre, pos, fis)
% Bloque Fuzzy Logic Controller que evalúa el FIS indicado.
f = B(sis, nombre, sprintf('fuzblock/Fuzzy Logic \nController'), pos, 'FIS', fis, ...
    'SimulateUsing', 'Interpreted execution', 'OutOfRangeInputValueMessage', 'none', ...
    'NoRuleFiredMessage', 'none', 'EmptyOutputFuzzySetMessage', 'none');
end

function s = agregar_planta(m, nombre, pos)
% Subsistema con los tres modelos acoplados:
%   FV_02 -> FT_01 ;  FV_01, FV_04 y FT_01 -> LT_01 ;  FV_01, FV_04, FV_03 y LT_01 -> TT_01
s = B(m, nombre, 'built-in/SubSystem', pos);

% ----- entradas y salidas
B(s, 'FV_01', 'built-in/Inport',  [30 263 60 277]);
B(s, 'FV_02', 'built-in/Inport',  [30 78 60 92]);
B(s, 'FV_03', 'built-in/Inport',  [30 533 60 547]);
B(s, 'FV_04', 'built-in/Inport',  [30 348 60 362]);
B(s, 'LT_01', 'built-in/Outport', [1010 263 1040 277]);
B(s, 'FT_01', 'built-in/Outport', [1010 78 1040 92]);
B(s, 'TT_01', 'built-in/Outport', [1010 518 1040 532]);

% ----- FLUJO:  FT(k) = ANFIS( FT(k-1), FV_02(k-d) )
B(s, 'retardo 0,7 s', 'built-in/Delay', [110 68 150 102], 'DelayLength', 'd_flujo', ...
    'InitialCondition', 'FV02_0', 'SampleTime', 'Ts_planta');
B(s, 'FT(k-1)', 'built-in/UnitDelay', [330 135 365 165], 'InitialCondition', 'FT0', ...
    'SampleTime', 'Ts_planta', 'Orientation', 'left');
B(s, 'entradas flujo', 'built-in/Mux', [215 55 220 115], 'Inputs', '2');
difuso(s, 'ANFIS flujo', [260 65 340 105], 'fis_flujo');
B(s, 'FT 0..100', 'built-in/Saturate', [390 70 430 100], 'UpperLimit', '100', 'LowerLimit', '0');
L(s, 'FV_02/1', 'retardo 0,7 s/1');
L(s, 'FT(k-1)/1', 'entradas flujo/1');         % el orden es el del FIS: [FT(k-1)  FV_02(k-d)]
L(s, 'retardo 0,7 s/1', 'entradas flujo/2');
L(s, 'entradas flujo/1', 'ANFIS flujo/1');
L(s, 'ANFIS flujo/1', 'FT 0..100/1');
L(s, 'FT 0..100/1', 'FT(k-1)/1');
L(s, 'FT 0..100/1', 'FT_01/1');

% ----- NIVEL:  dLT/dt = [ g(FV_01)/(1 + c4*FV_04) - kq*FT ] / 60
difuso(s, 'ANFIS FV_01 (g)', [110 250 190 290], 'fis_nivel');
B(s, 'g >= 0', 'built-in/Saturate', [230 255 270 285], 'UpperLimit', 'inf', 'LowerLimit', '0');
B(s, 'desajuste', 'built-in/Gain', [310 255 360 285], 'Gain', 'desajuste_g');
B(s, 'uno', 'built-in/Constant', [110 305 140 325], 'Value', '1');
B(s, 'c4', 'built-in/Gain', [110 340 160 370], 'Gain', 'c4');
B(s, '1 + c4 FV_04', 'built-in/Sum', [230 320 260 360], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'agua fria que entra', 'built-in/Product', [420 255 450 345], 'Inputs', '*/');
B(s, 'kq', 'built-in/Gain', [540 330 590 360], 'Gain', 'kq');
B(s, 'entra - sale', 'built-in/Sum', [640 255 670 285], 'Inputs', '+-', 'IconShape', 'rectangular');
B(s, 'a % por segundo', 'built-in/Gain', [720 255 770 285], 'Gain', '1/60');
B(s, 'Nivel', 'built-in/DiscreteIntegrator', [850 250 890 290], 'IntegratorMethod', 'Integration: Forward Euler', ...
    'SampleTime', 'Ts_planta', 'InitialCondition', 'LT0', 'LimitOutput', 'on', ...
    'UpperSaturationLimit', '100', 'LowerSaturationLimit', '0');
L(s, 'FV_01/1', 'ANFIS FV_01 (g)/1');
L(s, 'ANFIS FV_01 (g)/1', 'g >= 0/1');
L(s, 'g >= 0/1', 'desajuste/1');
L(s, 'FV_04/1', 'c4/1');
L(s, 'uno/1', '1 + c4 FV_04/1');
L(s, 'c4/1', '1 + c4 FV_04/2');
L(s, 'desajuste/1', 'agua fria que entra/1');
L(s, '1 + c4 FV_04/1', 'agua fria que entra/2');
L(s, 'agua fria que entra/1', 'entra - sale/1');
L(s, 'FT 0..100/1', 'kq/1');
L(s, 'kq/1', 'entra - sale/2');
L(s, 'entra - sale/1', 'a % por segundo/1');
L(s, 'a % por segundo/1', 'Nivel/1');
L(s, 'Nivel/1', 'LT_01/1');

% ----- TEMPERATURA:  dTT/dt = [ (fria+ka)(Tc-TT) + qh(Th-TT) ] / (LT+h0) / 60
B(s, 'ka', 'built-in/Constant', [330 405 370 425], 'Value', 'ka');
B(s, 'fria + ka', 'built-in/Sum', [470 395 500 425], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'Tc', 'built-in/Constant', [330 445 370 465], 'Value', 'Tc');
B(s, 'Tc - TT', 'built-in/Sum', [470 440 500 470], 'Inputs', '+-', 'IconShape', 'rectangular');
B(s, 'enfria', 'built-in/Product', [550 400 580 465], 'Inputs', '2');
B(s, 'retardo 30 s', 'built-in/Delay', [110 523 150 557], 'DelayLength', 'round(ret_temp/Ts_planta)', ...
    'InitialCondition', 'FV03_0', 'SampleTime', 'Ts_planta');
difuso(s, 'ANFIS FV_03 (qh)', [190 520 270 560], 'fis_temp');
B(s, 'qh >= 0', 'built-in/Saturate', [310 525 350 555], 'UpperLimit', 'inf', 'LowerLimit', '0');
B(s, 'Th', 'built-in/Constant', [330 590 370 610], 'Value', 'Th');
B(s, 'Th - TT', 'built-in/Sum', [430 585 460 615], 'Inputs', '+-', 'IconShape', 'rectangular');
B(s, 'calienta', 'built-in/Product', [530 530 560 610], 'Inputs', '2');
B(s, 'balance', 'built-in/Sum', [620 485 650 515], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'h0', 'built-in/Constant', [530 655 570 675], 'Value', 'h0');
B(s, 'LT + h0', 'built-in/Sum', [620 640 650 670], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'dividir por volumen', 'built-in/Product', [710 490 740 560], 'Inputs', '*/');
B(s, 'a grados por segundo', 'built-in/Gain', [780 510 830 540], 'Gain', '1/60');
B(s, 'Temperatura', 'built-in/DiscreteIntegrator', [880 505 920 545], 'IntegratorMethod', 'Integration: Forward Euler', ...
    'SampleTime', 'Ts_planta', 'InitialCondition', 'TT0');
L(s, 'FV_03/1', 'retardo 30 s/1');
L(s, 'retardo 30 s/1', 'ANFIS FV_03 (qh)/1');
L(s, 'ANFIS FV_03 (qh)/1', 'qh >= 0/1');
L(s, 'qh >= 0/1', 'calienta/1');
L(s, 'Th/1', 'Th - TT/1');            L(s, 'Temperatura/1', 'Th - TT/2');
L(s, 'Th - TT/1', 'calienta/2');
L(s, 'agua fria que entra/1', 'fria + ka/1');   L(s, 'ka/1', 'fria + ka/2');
L(s, 'Tc/1', 'Tc - TT/1');            L(s, 'Temperatura/1', 'Tc - TT/2');
L(s, 'fria + ka/1', 'enfria/1');      L(s, 'Tc - TT/1', 'enfria/2');
L(s, 'enfria/1', 'balance/1');        L(s, 'calienta/1', 'balance/2');
L(s, 'Nivel/1', 'LT + h0/1');         L(s, 'h0/1', 'LT + h0/2');
L(s, 'balance/1', 'dividir por volumen/1');
L(s, 'LT + h0/1', 'dividir por volumen/2');
L(s, 'dividir por volumen/1', 'a grados por segundo/1');
L(s, 'a grados por segundo/1', 'Temperatura/1');
L(s, 'Temperatura/1', 'TT_01/1');

end

function agregar_ff_nivel(m, nombre, pos)
% FV_01_ff = g^-1( kq * FT_01 * (1 + c4*FV_04) )
s = B(m, nombre, 'built-in/SubSystem', pos);
B(s, 'FT_01', 'built-in/Inport', [30 43 60 57]);
B(s, 'FV_04', 'built-in/Inport', [30 123 60 137]);
B(s, 'kq', 'built-in/Gain', [100 35 150 65], 'Gain', 'kq');
B(s, 'uno', 'built-in/Constant', [100 85 130 105], 'Value', '1');
B(s, 'c4', 'built-in/Gain', [100 115 150 145], 'Gain', 'c4');
B(s, '1 + c4 FV_04', 'built-in/Sum', [200 95 230 135], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'entrada necesaria', 'built-in/Product', [280 35 310 125], 'Inputs', '2');
B(s, 'inversa de g', 'built-in/Lookup_n-D', [360 60 440 100], 'NumberOfTableDimensions', '1', ...
    'BreakpointsForDimension1', 'ff.inv_g_q', 'Table', 'ff.inv_g_u', 'ExtrapMethod', 'Clip', ...
    'UseLastTableValue', 'on');
B(s, 'FV_01_ff', 'built-in/Outport', [490 73 520 87]);
L(s, 'FT_01/1', 'kq/1');             L(s, 'FV_04/1', 'c4/1');
L(s, 'uno/1', '1 + c4 FV_04/1');     L(s, 'c4/1', '1 + c4 FV_04/2');
L(s, 'kq/1', 'entrada necesaria/1'); L(s, '1 + c4 FV_04/1', 'entrada necesaria/2');
L(s, 'entrada necesaria/1', 'inversa de g/1');
L(s, 'inversa de g/1', 'FV_01_ff/1');
end

function agregar_ff_temp(m, nombre, pos)
% FV_03_ff = qh^-1( (fria + ka) * (SP_t-Tc) / (Th-SP_t) ),   fria = g(FV_01)/(1 + c4*FV_04)
s = B(m, nombre, 'built-in/SubSystem', pos);
B(s, 'SP_t',  'built-in/Inport', [30 43 60 57]);
B(s, 'FV_01', 'built-in/Inport', [30 143 60 157]);
B(s, 'FV_04', 'built-in/Inport', [30 233 60 247]);
B(s, 'curva g', 'built-in/Lookup_n-D', [100 130 180 170], 'NumberOfTableDimensions', '1', ...
    'BreakpointsForDimension1', 'ff.u', 'Table', 'ff.g', 'ExtrapMethod', 'Clip', 'UseLastTableValue', 'on');
B(s, 'uno', 'built-in/Constant', [100 195 130 215], 'Value', '1');
B(s, 'c4', 'built-in/Gain', [100 225 150 255], 'Gain', 'c4');
B(s, '1 + c4 FV_04', 'built-in/Sum', [200 205 230 245], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'agua fria que entra', 'built-in/Product', [280 135 310 225], 'Inputs', '*/');
B(s, 'ka', 'built-in/Constant', [280 255 320 275], 'Value', 'ka');
B(s, 'fria + ka', 'built-in/Sum', [370 165 400 205], 'Inputs', '++', 'IconShape', 'rectangular');
B(s, 'Tc', 'built-in/Constant', [100 75 140 95], 'Value', 'Tc');
B(s, 'SP - Tc', 'built-in/Sum', [190 40 220 70], 'Inputs', '+-', 'IconShape', 'rectangular');
B(s, 'Th', 'built-in/Constant', [100 5 140 25], 'Value', 'Th');
B(s, 'Th - SP', 'built-in/Sum', [190 0 220 30], 'Inputs', '+-', 'IconShape', 'rectangular');
B(s, 'qh necesario', 'built-in/Product', [460 30 490 200], 'Inputs', '**/');
B(s, 'inversa de qh', 'built-in/Lookup_n-D', [540 95 620 135], 'NumberOfTableDimensions', '1', ...
    'BreakpointsForDimension1', 'ff.inv_qh_q', 'Table', 'ff.inv_qh_u', 'ExtrapMethod', 'Clip', ...
    'UseLastTableValue', 'on');
B(s, 'FV_03_ff', 'built-in/Outport', [670 108 700 122]);
L(s, 'FV_01/1', 'curva g/1');          L(s, 'FV_04/1', 'c4/1');
L(s, 'uno/1', '1 + c4 FV_04/1');       L(s, 'c4/1', '1 + c4 FV_04/2');
L(s, 'curva g/1', 'agua fria que entra/1');
L(s, '1 + c4 FV_04/1', 'agua fria que entra/2');
L(s, 'agua fria que entra/1', 'fria + ka/1');   L(s, 'ka/1', 'fria + ka/2');
L(s, 'SP_t/1', 'SP - Tc/1');           L(s, 'Tc/1', 'SP - Tc/2');
L(s, 'Th/1', 'Th - SP/1');             L(s, 'SP_t/1', 'Th - SP/2');
L(s, 'SP - Tc/1', 'qh necesario/1');
L(s, 'fria + ka/1', 'qh necesario/2');
L(s, 'Th - SP/1', 'qh necesario/3');
L(s, 'qh necesario/1', 'inversa de qh/1');
L(s, 'inversa de qh/1', 'FV_03_ff/1');
end
