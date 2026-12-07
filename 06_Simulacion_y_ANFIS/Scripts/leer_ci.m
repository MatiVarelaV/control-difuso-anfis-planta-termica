function ci = leer_ci(archivo)
% Lee las asignaciones numéricas de la rutina CI (por ejemplo "Ku_n := 0.5;"
% o "s_n[1] := 23.795;"). Las que asignan otra variable (yk1_f := FT_01) se
% resuelven al arrancar la simulación.
txt = fileread(archivo);
i1  = strfind(txt, '<Routine Name="CI"');
i2  = strfind(txt(i1:end), '</Routine>');
bloque = txt(i1 : i1 + i2(1));
lineas = regexp(bloque, '<!\[CDATA\[(.*?)\]\]>', 'tokens');
ci = struct();
for i = 1:numel(lineas)
    L = regexprep(lineas{i}{1}, '//.*', '');
    t = regexp(L, '^\s*(?<nom>\w+)\s*\[?(?<ind>\d*)\]?\s*:=\s*(?<val>[-+]?[\d\.eE+-]+)\s*;', 'names', 'once');
    if isempty(t), continue, end
    v = str2double(t.val);
    if isnan(v), continue, end
    if isempty(t.ind)
        ci.(t.nom) = v;
    else
        ci.(t.nom)(str2double(t.ind) + 1) = v;  % en el PLC los arreglos parten en 0
    end
end
% estados que el PLC parte en cero
z = {'dek_f', 'dek_n', 'dek_t', 'dek_c', 'duk_ff_n', 'duk_ff_t', 'duk_c', 'gs_f', 'z_f', 'z_n', 'z_t', 'z_c', 'uk1ff_n', 'uk1ff_t'};
for i = 1:numel(z), if ~isfield(ci, z{i}), ci.(z{i}) = 0; end, end
end
