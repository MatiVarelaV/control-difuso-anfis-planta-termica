function r = simular_plc(ci, cambios, consignas, Tfin, dt, ruido, fis_flujo, d_flujo, ff, kq, c4, Tc, Th, h0, ka, ret_temp, FV04)
% SIMULAR_PLC  Programa del PLC (rutinas ST del L5X traducidas) sobre la planta identificada.
%
%   ci        parámetros de la rutina CI (leer_ci)
%   cambios   struct con los parámetros del CI que se cambian en esta corrida
%   consignas función del tiempo [s] que devuelve struct('SP_n', 'SP_t', 'dSP_f')
%   Tfin, dt  duración y paso [s] (dt = ciclo del PLC, 0,1 s)
%   ruido     desviación estándar del ruido de LT, FT y TT
%   el resto: modelos de planta de cargar_modelos y la apertura fija de FV_04
%
% Parte en equilibrio (FV_02 = 20 %, nivel 50 %, 25 °C) con los tres lazos en
% automático y sin salto. Igual que en el PLC, el programa corre cada 100 ms:
% flujo cada 0,1 s, nivel cada 0,5 s y temperatura cada 1 s. No se simula
% SEGURIDAD. Lo usan paso8_simular_flc, paso9_ff_desacoplador y
% paso11_supervisor_flujo. Si cambios trae TT0, se parte en esa temperatura;
% si trae sw_sup = 1, corre además el supervisor de flujo (SUP_FT).
rng(1);                                          % el mismo ruido en todas las corridas
n  = round(Tfin / dt);
nd_f = d_flujo;                                  % retardo de FV_02 en el modelo de flujo [muestras de 0,1 s]
nd_t = round(ret_temp / dt);                     % retardo de FV_03 en el modelo de temperatura
TT0 = 25;
if isfield(cambios, 'TT0'), TT0 = cambios.TT0; end

% --- Punto de equilibrio de partida: FV_02 = 20 %, nivel 50 %, temperatura TT0
FV02 = 20;  FT = 40;
for k = 1:300, FT = evalfis(fis_flujo, [FT FV02]); end
fria  = kq * FT;                                 % en equilibrio entra lo mismo que sale
FV01  = interp1(ff.inv_g_q, ff.inv_g_u, fria * (1 + c4 * FV04));
qh_eq = (fria + ka) * (TT0 - Tc) / (Th - TT0);
FV03  = interp1(ff.inv_qh_q, ff.inv_qh_u, qh_eq);
LT = 50;  TT = TT0;
hist02 = FV02 * ones(nd_f + 1, 1);              % historia de las válvulas (buffers circulares para los retardos)
hist03 = FV03 * ones(nd_t + 1, 1);

% --- Planta en tablas: mismo resultado que evalfis/interp1, mucho más rápido.
% El ANFIS de flujo usa AND = producto y una sola función de pertenencia sobre
% FT(k-1), así que para cada FV_02 es lineal: FT(k) = Af(FV_02)*FT(k-1) + Bf(FV_02).
du = 0.05;  uu = (0:du:100)';
Bf = evalfis(fis_flujo, [zeros(size(uu)) uu]);
Af = (evalfis(fis_flujo, [100 * ones(size(uu)) uu]) - Bf) / 100;
dug = ff.u(2) - ff.u(1);                         % g y qh están en una grilla uniforme de 0 a 100

% --- PLC: CI + arranque sin salto, en automático
s = ci;
s.FT_01 = FT;  s.LT_01 = LT;  s.TT_01 = TT;
s.FV_01 = FV01;  s.FV_02 = FV02;  s.FV_03 = FV03;
s.yk_n = LT;  s.yk1_n = LT;  s.yk1_f = FT;  s.yk1_t = TT;  s.yk1_c = LT;
s.uk1_n = FV01;  s.uk1_f = FV02;  s.uk1_t = FV03;
s.SP_n = 50;  s.SP_t = TT0;  s.SP_f = FT;  SPf0 = FT;
s.sw_am_f = 1;  s.sw_am_n = 1;  s.sw_am_t = 1;
s.sw_sup = 0;  s.dsp_sup = 0;  s.SPf_op = FT;
for f = fieldnames(cambios)', s.(f{1}) = cambios.(f{1}); end   % parámetros de la configuración
s = FF_LT(s);  s = FF_TT(s);                     % deja uk1ff_* en el valor actual (sin salto inicial)

r.t = (0:n-1)' * dt;
[r.LT, r.TT, r.FT, r.FV01, r.FV02, r.FV03, r.SP_n, r.SP_t, r.SP_f] = deal(zeros(n, 1));
for k = 1:n
    % ----- consignas de la prueba
    c = consignas(r.t(k));
    s.SP_n = c.SP_n;  s.SP_t = c.SP_t;
    s.SPf_op = SPf0 + c.dSP_f;                   % consigna de flujo del operador
    s.SP_f = s.SPf_op + s.sw_sup * s.dsp_sup;    % más la corrección del supervisor

    % ----- PLC: lee sensores (con ruido) y ejecuta un ciclo de 100 ms
    s.FT_01 = FT + ruido.FT * randn;
    s.LT_01 = LT + ruido.LT * randn;
    s.TT_01 = TT + ruido.TT * randn;
    s = TEMPO_FLUJO(s, k);
    s = TEMPO_LEVEL(s, k);
    s = TEMPO_TEMP(s, k);

    % ----- planta: un paso de 0,1 s con las válvulas que dejó el PLC
    w2 = mod(k - 1, nd_f + 1) + 1;  hist02(w2) = s.FV_02;  u02 = hist02(mod(w2, nd_f + 1) + 1);   % FV_02 de hace nd_f pasos
    w3 = mod(k - 1, nd_t + 1) + 1;  hist03(w3) = s.FV_03;  u03 = hist03(mod(w3, nd_t + 1) + 1);   % FV_03 de hace nd_t pasos
    FT   = min(max(tabla(u02, du, Af) * FT + tabla(u02, du, Bf), 0), 100);
    fria = tabla(s.FV_01, dug, ff.g) / (1 + c4 * FV04);
    LT   = min(max(LT + dt / 60 * (fria - kq * FT), 0), 100);
    qh   = tabla(u03, dug, ff.qh);
    TT   = TT + dt / 60 * ((fria + ka) * (Tc - TT) + qh * (Th - TT)) / (LT + h0);

    r.LT(k) = LT;  r.TT(k) = TT;  r.FT(k) = FT;
    r.FV01(k) = s.FV_01;  r.FV02(k) = s.FV_02;  r.FV03(k) = s.FV_03;
    r.SP_n(k) = s.SP_n;  r.SP_t(k) = s.SP_t;  r.SP_f(k) = s.SP_f;
end
end

function y = tabla(x, dx, Y)
% Interpolación lineal en una tabla Y con grilla uniforme 0:dx:100 (x se limita a 0..100).
i  = min(max(x, 0), 100) / dx;
i0 = min(floor(i), numel(Y) - 2);
y  = Y(i0 + 1) + (i - i0) * (Y(i0 + 2) - Y(i0 + 1));
end

%% ================= rutinas del PLC (traducción del L5X) =================
function s = TEMPO_FLUJO(s, k)
% Periodo Tm_HMI_f; con ciclo de 100 ms el temporizador se cumple cada Tm_HMI_f/100 ciclos.
if mod(k, round(s.Tm_HMI_f / s.Tm_ms)) == 0
    s.Tm_f = s.Tm_HMI_f / 1000;
    s = GS_FT(s);
    s = FLC_FT_01(s);
end
end

function s = TEMPO_LEVEL(s, k)
if s.sw_filtro_n                                 % filtro del nivel: corre en cada ciclo
    s.yk_n = s.yk_n + (s.LT_01 - s.yk_n) * s.Tm_ms / (1000 * s.tau_filtro_n + s.Tm_ms);
else
    s.yk_n = s.LT_01;
end
if mod(k, round(s.Tm_HMI / s.Tm_ms)) == 0
    s.Tm_n = s.Tm_HMI / 1000;
    s = FF_LT(s);
    s = FLC_LT_01(s);
end
end

function s = TEMPO_TEMP(s, k)
if mod(k, round(s.Tm_HMI_t / s.Tm_ms)) == 0
    s.Tm_t = s.Tm_HMI_t / 1000;
    s = FF_TT(s);
    s = FLC_LT_TT(s);
    s = FLC_TT_01(s);
    if s.sw_sup, s = SUP_FT(s); end
end
end

function s = SUP_FT(s)
% Supervisor difuso flujo -> temperatura (control de posición de válvula).
% FV_03 solo calienta entre umin_t (mínimo del calefont) y umax_t (sobre eso
% casi no aporta). Cuando se queda sin margen, el supervisor mueve la consigna
% de flujo: menos flujo = menos agua fría = más temperatura. Corre con el reloj
% del lazo de temperatura y deja la corrección en dsp_sup, acotada para que
% SP_f quede entre ft_min y ft_max.
uc = (s.umin_t + s.umax_t) / 2;                  % posición normalizada de FV_03: -1 abajo, 0 centro, +1 arriba
pn = (s.FV_03 - uc) / ((s.umax_t - s.umin_t) / 2);
mA = min(max((pn - 0.5) / 0.4, 0), 1);           % "arriba" y "abajo": desde la mitad del recorrido; 1 a 90 %
mB = min(max((-pn - 0.5) / 0.4, 0), 1);
mM = 1 - max(mA, mB);
en = min(max(s.Ke_sup * (s.SP_t - s.TT_01), -1), 1);   % error de temperatura normalizado
mN = max(-en, 0);  mZ = 1 - abs(en);  mP = max(en, 0);
% reglas (Sugeno de orden cero, Y = min):
%   arriba y falta calor       -> bajar flujo fuerte (-1)
%   arriba y en consigna       -> bajar flujo suave (-0,4), para devolver FV_03 al centro
%   abajo y sobra calor        -> subir flujo fuerte (+1)
%   abajo y en consigna        -> subir flujo suave (+0,4)
%   centro, o el error ya corrige la válvula -> nada (0)
w = [min(mA, mP) min(mA, mZ) min(mB, mN) min(mB, mZ) mM min(mA, mN) min(mB, mP)];
c = [-1 -0.4 1 0.4 0 0 0];
s.z_sup = sum(w .* c) / max(sum(w), 1e-6);
s.dsp_sup = s.dsp_sup + s.Ku_sup * s.Tm_t * s.z_sup;
s.dsp_sup = min(max(s.dsp_sup, s.ft_min - s.SPf_op), s.ft_max - s.SPf_op);
end

function s = GS_FT(s)
if s.sw_gs_f && s.FV_02 < 30
    s.gs_f = 0.24948;
elseif s.sw_gs_f && s.FV_02 >= 70
    s.gs_f = 3.0423;
else
    s.gs_f = 1.0;
end
end

function s = FF_LT(s)
% Feedforward de nivel: mide la perturbación (FT_01, el agua que sale) y mueve
% FV_01 según la tabla s_n, antes de que el nivel alcance a cambiar.
mu = [(50 - s.FT_01) / 50, 1 - abs(s.FT_01 - 50) / 50, (s.FT_01 - 50) / 50];
mu = min(max(mu, 0), 1);
if sum(mu) > 0
    s.ukff_n = sum(mu .* s.s_n) / sum(mu);
else
    s.ukff_n = s.uk1ff_n;
end
if s.sw_ff_n && s.sw_am_n
    s.duk_ff_n = s.kff_n * (s.ukff_n - s.uk1ff_n);
else
    s.duk_ff_n = 0;
end
s.uk1ff_n = s.ukff_n;
end

function s = FF_TT(s)
% En el PLC se llama "FF de temperatura", pero es un desacoplador estático: el
% flujo de salida no cambia la temperatura del estanque; la cambia el agua fría
% que mete el lazo de nivel. Con FT_01 anticipa cuánto va a abrir FV_01 (por eso
% solo actúa si también está encendido el FF de nivel) y mueve FV_03 según s_t.
% Además calcula g_t, la ganancia del FLC de temperatura según el nivel.
mu  = min(max([(50 - s.FT_01) / 50, 1 - abs(s.FT_01 - 50) / 50, (s.FT_01 - 50) / 50], 0), 1);
mug = min(max([(50 - s.yk_n) / 40, 1 - abs(s.yk_n - 50) / 40, (s.yk_n - 50) / 40], 0), 1);
if sum(mu) > 0
    s.ukff_t = sum(mu .* s.s_t) / sum(mu);
else
    s.ukff_t = s.uk1ff_t;
end
if s.sw_ff_t && s.sw_ff_n && s.sw_am_n && s.sw_am_t
    s.duk_ff_t = s.kff_n * s.kff_t * (s.ukff_t - s.uk1ff_t);
else
    s.duk_ff_t = 0;
end
s.uk1ff_t = s.ukff_t;
if s.sw_g_t && sum(mug) > 0
    s.g_t = sum(mug .* s.sg_t) / sum(mug);
else
    s.g_t = 1;
end
end

function z = motor5(ekn, dekn)
% Motor difuso de 5x5 reglas de nivel, compensador y temperatura (es el mismo en las tres rutinas):
% etiquetas NB, NS, Z, PS, PB de ancho 0,35 con hombros; regla: salida N si i+j < 4,
% Z si i+j = 4, P si i+j > 4 (índices desde 0); min para el Y, max para agregar;
% salida = (P - N) / (N + Z + P).
c  = [-0.7 -0.35 0 0.35 0.7];
me = [(-ekn - 0.35) / 0.35, 1 - abs(ekn - c(2:4)) / 0.35, (ekn - 0.35) / 0.35];
md = [(-dekn - 0.35) / 0.35, 1 - abs(dekn - c(2:4)) / 0.35, (dekn - 0.35) / 0.35];
me = min(max(me, 0), 1);  md = min(max(md, 0), 1);
b = zeros(1, 3);
for i = 0:4
    for j = 0:4
        a = min(me(i+1), md(j+1));
        if i + j < 4, k = 1; elseif i + j == 4, k = 2; else, k = 3; end
        b(k) = max(b(k), a);
    end
end
if sum(b) > 0, z = (b(3) - b(1)) / sum(b); else, z = 0; end
end

function [ekn, dekn, dek] = normalizar_ed(ek, dek, nbe, nbde, Ke, Kde)
% Banda muerta, normalización y saturación a +-1 (igual en las cuatro rutinas).
if abs(ek) < nbe, ek = 0; end
ekn = Ke * ek;
if abs(dek) < nbde, dekn = 0; else, dekn = Kde * dek; end
ekn  = min(max(ekn, -1), 1);
dekn = min(max(dekn, -1), 1);
end

function s = FLC_FT_01(s)
ek = s.SP_f - s.FT_01;
s.dek_f = (s.tau_f * s.dek_f + s.yk1_f - s.FT_01) / (s.tau_f + s.Tm_f);
[ekn, dekn] = normalizar_ed(ek, s.dek_f, s.nbe_f, s.nbde_f, s.Ke_f, s.Kde_f);
me = max([-ekn, 1 - abs(ekn), ekn], 0);          % 3 etiquetas: N, Z, P
md = max([-dekn, 1 - abs(dekn), dekn], 0);
b = zeros(1, 3);
for i = 0:2
    for j = 0:2
        a = min(me(i+1), md(j+1));
        if i + j < 2, k = 1; elseif i + j == 2, k = 2; else, k = 3; end
        b(k) = max(b(k), a);
    end
end
if sum(b) > 0, s.z_f = (b(3) - b(1)) / sum(b); else, s.z_f = 0; end
duk = s.Ku_f * s.Tm_f * s.z_f * s.gs_f;
duk = min(max(duk, -s.dumax_f * s.Tm_f), s.dumax_f * s.Tm_f);
if s.sw_am_f
    s.FV_02 = s.uk1_f + duk;
elseif s.sw_st_f
    s.SP_f = s.FT_01;
end
s.FV_02 = min(max(s.FV_02, s.umin_f), s.umax_f);
s.yk1_f = s.FT_01;  s.uk1_f = s.FV_02;
end

function s = FLC_LT_01(s)
ek = s.SP_n - s.yk_n;
s.dek_n = (s.tau_n * s.dek_n + s.yk1_n - s.yk_n) / (s.tau_n + s.Tm_n);
[ekn, dekn] = normalizar_ed(ek, s.dek_n, s.nbe_n, s.nbde_n, s.Ke_n, s.Kde_n);
s.z_n = motor5(ekn, dekn);
duk = s.Ku_n * s.Tm_n * s.z_n + s.duk_ff_n;
duk = min(max(duk, -s.dumax_n * s.Tm_n), s.dumax_n * s.Tm_n);
if s.sw_am_n
    s.FV_01 = s.uk1_n + duk;
elseif s.sw_st_n
    s.SP_n = s.yk_n;
end
s.FV_01 = min(max(s.FV_01, s.umin_n), s.umax_n);
s.yk1_n = s.yk_n;  s.uk1_n = s.FV_01;
end

function s = FLC_LT_TT(s)
% Desacoplador difuso nivel -> temperatura: el mismo motor 5x5 sobre el error de
% nivel; su salida se suma al incremento de FV_03 en FLC_TT_01.
ek = s.SP_n - s.yk_n;
s.dek_c = (s.tau_c * s.dek_c + s.yk1_c - s.yk_n) / (s.tau_c + s.Tm_t);
[ekn, dekn] = normalizar_ed(ek, s.dek_c, s.nbe_c, s.nbde_c, s.Ke_c, s.Kde_c);
s.z_c = motor5(ekn, dekn);
if s.sw_am_n && s.sw_am_t
    s.duk_c = s.Ku_c * s.Tm_t * s.z_c;
else
    s.duk_c = 0;
end
s.yk1_c = s.yk_n;
end

function s = FLC_TT_01(s)
ek = s.SP_t - s.TT_01;
s.dek_t = (s.tau_t * s.dek_t + s.yk1_t - s.TT_01) / (s.tau_t + s.Tm_t);
[ekn, dekn] = normalizar_ed(ek, s.dek_t, s.nbe_t, s.nbde_t, s.Ke_t, s.Kde_t);
s.z_t = motor5(ekn, dekn);
duk = s.Ku_t * s.Tm_t * s.z_t * s.g_t + s.duk_c + s.duk_ff_t;
duk = min(max(duk, -s.dumax_t * s.Tm_t), s.dumax_t * s.Tm_t);
if s.sw_am_t
    s.FV_03 = s.uk1_t + duk;
elseif s.sw_st_t
    s.SP_t = s.TT_01;
end
s.FV_03 = min(max(s.FV_03, s.umin_t), s.umax_t);
s.yk1_t = s.TT_01;  s.uk1_t = s.FV_03;
end
