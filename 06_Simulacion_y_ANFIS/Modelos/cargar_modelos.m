% CARGAR_MODELOS  Deja en el workspace todo lo que usan los modelos de Simulink.
%
% Cada modelo (planta_anfis.slx, lazo_ff.slx) lo ejecuta solo al iniciar la
% simulación. También se puede ejecutar a mano para mirar las variables.
% Los valores "por defecto" solo se asignan si la variable no existe, para
% que se puedan cambiar desde el workspace o desde un script.

carpeta_modelos = fileparts(mfilename('fullpath'));

% --- Flujo:  FT(k) = fis_flujo( FT(k-1), FV_02(k-d_flujo) ),  muestras de 0,1 s
S = load(fullfile(carpeta_modelos, 'anfis_flujo.mat'));
fis_flujo = S.fis;
fis_flujo.Inputs(1).Range = [0 100];
fis_flujo.Inputs(2).Range = [0 100];
d_flujo   = S.d;

% --- Nivel:  dLT/dt = [ g(FV_01)/(1 + c4*FV_04) - kq*FT_01 ] / 60      (g = fis_nivel, en %/min)
S = load(fullfile(carpeta_modelos, 'anfis_nivel.mat'));
fis_nivel = S.fis;
kq        = S.kq;
c4        = S.c4;                       % cuánto le quita FV_04 al agua de FV_01

% --- Temperatura:  dTT/dt = [ (fria+ka)(Tc-TT) + qh(Th-TT) ] / (LT+h0) / 60
%     fria = g(FV_01)/(1 + c4*FV_04),  qh = fis_temp
S = load(fullfile(carpeta_modelos, 'anfis_temperatura.mat'));
fis_temp = S.fis;
Tc = S.par.Tc;   Th = S.par.Th;   h0 = S.par.h0;   ka = S.par.ka;
ret_temp = S.par.d * S.par.Ts;          % retardo de FV_03 en segundos

% --- Tablas del feedforward (paso 5)
S  = load(fullfile(carpeta_modelos, 'ff.mat'));
ff = S.ff;

Ts_planta = 0.1;                        % paso de la simulación [s]

% --- Valores por defecto
if ~exist('LT0', 'var'),   LT0 = 50;    end     % condiciones iniciales
if ~exist('FT0', 'var'),   FT0 = 44.5;  end
if ~exist('TT0', 'var'),   TT0 = 25;    end
if ~exist('FV02_0', 'var'), FV02_0 = 20; end    % lo que había en las válvulas antes de t = 0
if ~exist('FV03_0', 'var'), FV03_0 = 15.6; end
if ~exist('FV04', 'var'),  FV04 = 30;   end     % chaqueta: fija en la condición de trabajo
if ~exist('desajuste_g', 'var'), desajuste_g = 1; end   % 1 = la planta es igual al modelo
if ~exist('usar_ff', 'var'), usar_ff = 1; end           % 1 = con FF, 0 = sin FF
if ~exist('Kp_n', 'var'),  Kp_n = 4;    end     % PI de prueba del nivel
if ~exist('Ki_n', 'var'),  Ki_n = 0.1;  end
if ~exist('Kp_t', 'var'),  Kp_t = 0.5;  end     % PI de prueba de la temperatura
if ~exist('Ki_t', 'var'),  Ki_t = 0.005; end
if ~exist('bL0', 'var'),   bL0 = 0;     end     % valor inicial de cada integrador
if ~exist('bT0', 'var'),   bT0 = 0;     end

clear S carpeta_modelos
