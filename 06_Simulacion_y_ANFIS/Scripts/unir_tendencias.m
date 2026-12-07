function E = unir_tendencias(A, B, nombre)
% UNIR_TENDENCIAS  Junta dos tendencias grabadas al mismo tiempo en una sola.
%
%   El 1 y el 7 de octubre se grabaron dos tendencias en paralelo (nivel/flujo
%   y temperatura). Aquí se alinean con su hora de inicio y se recorta al
%   tramo común. Si un tag está en las dos, se conserva el de A.

assert(A.Ts == B.Ts, 'Las tendencias deben tener el mismo período de muestreo.');
Ts = A.Ts;

d  = round(seconds(B.inicio - A.inicio) / Ts);   % muestras que B parte después de A
ia = (max(d, 0) + 1 : height(A.datos))';
ib = (max(-d, 0) + 1 : height(B.datos))';
n  = min(numel(ia), numel(ib));
ia = ia(1:n);  ib = ib(1:n);

nuevos   = setdiff(B.datos.Properties.VariableNames, A.datos.Properties.VariableNames, 'stable');
E.nombre = string(nombre);
E.Ts     = Ts;
E.inicio = A.inicio + seconds((ia(1) - 1) * Ts);
E.t      = (0:n - 1)' * Ts;
E.datos  = [A.datos(ia, :), B.datos(ib, nuevos)];
end
