function E = importar_excel(archivo)
% IMPORTAR_EXCEL  Lee los ensayos que llegaron como Excel (.xlsx) en vez de CSV.
%
%   E = importar_excel(archivo) devuelve la misma estructura que
%   importar_tendencia: nombre, Ts, inicio, t y datos (una columna por tag).
%
%   Particularidades de estos archivos, que aquí se corrigen:
%     - Los valores vienen como enteros sin el punto decimal (57108837 es
%       57.108837): se dividen por 1e6. Los ceros quedaron como texto.
%     - flujo1 y nivel_10_09 traen una fila cada 10 ms, pero el PLC renueva
%       el dato cada 100 ms: se conserva 1 de cada 10 filas.
%     - En Temperatura.xlsx las columnas de valores quedaron corridas hacia
%       arriba respecto de las de fecha y hora: se leen por separado y se
%       empareja la primera muestra con la primera hora.
%     - Las columnas "_k-1" agregadas a mano se descartan.

C = readcell(archivo);

% Columnas de tags: celdas de texto con forma LT_01, FV_03, ...
es_tag = cellfun(@(x) (ischar(x) || isstring(x)) && ~isempty(regexp(char(x), '^(LT|FT|TT|FV)_\d+$', 'once')), C);
[fila, col] = find(es_tag);
fila = fila(1);                                   % fila de los nombres
col  = sort(col)';
nombres = string(C(fila, col));

% Valores bajo esos nombres. Los números vienen sin el punto decimal; los que
% Excel dejó como texto (por ejemplo "0.000000") ya traen su punto.
bloque  = C(fila + 1:end, col);
es_num  = cellfun(@(x) isnumeric(x) && isscalar(x), bloque);
es_txt  = cellfun(@(x) ischar(x) || isstring(x), bloque);
valores = nan(size(bloque));
valores(es_num) = cell2mat(bloque(es_num)) / 1e6;
valores(es_txt) = str2double(string(bloque(es_txt)));
valores = valores(all(~isnan(valores), 2), :);

% Horas: filas que empiezan con "Datos"; hora como fracción de día y milisegundos
es_dato = cellfun(@(x) (ischar(x) || isstring(x)) && string(x) == "Datos", C(:, 1));
seg     = cell2mat(C(es_dato, 3)) * 86400 + cell2mat(C(es_dato, 4)) / 1000;
Ts      = round(median(diff(seg)), 3);
fecha   = C{find(es_dato, 1), 2};
if ~isdatetime(fecha), fecha = datetime(string(fecha), 'InputFormat', 'M/d/uuuu'); end
inicio  = dateshift(fecha, 'start', 'day') + seconds(seg(1));

n = min(size(valores, 1), numel(seg));
valores = valores(1:n, :);

if Ts < 0.1                                       % filas repetidas: 1 de cada 10
    paso    = round(0.1 / Ts);
    valores = valores(1:paso:end, :);
    Ts      = 0.1;
end

[~, base] = fileparts(archivo);
E.nombre = string(base);
E.Ts     = Ts;
E.inicio = inicio;
E.t      = (0:size(valores, 1) - 1)' * Ts;
E.datos  = array2table(valores, 'VariableNames', cellstr(nombres));
end
