function E = importar_tendencia(archivo)
% IMPORTAR_TENDENCIA  Lee una tendencia exportada desde el PLC (Studio 5000).
%
%   E = importar_tendencia(archivo) devuelve una estructura con:
%     E.nombre  nombre del archivo
%     E.Ts      período de muestreo [s]
%     E.inicio  fecha y hora de la primera muestra (datetime)
%     E.t       tiempo desde la primera muestra [s]
%     E.datos   tabla con una columna por tag (LT_01, FV_01, SP_n, ...)
%
%   Acepta los dos formatos que hay en "Datos de la planta":
%     - separado por comas, valores entre comillas (exportación original)
%     - separado por punto y coma, reguardado desde Excel. En estos Excel
%       convirtió "21.173010" en "21.173.010"; aquí se corrige quitando los
%       puntos y dividiendo por 1e6 (la exportación siempre trae 6 decimales).
%   Las columnas "_k-1" agregadas a mano en Excel se descartan: los
%   regresores se construyen después en MATLAB.

lineas = readlines(archivo, 'Encoding', 'ISO-8859-1');
lineas = lineas(strlength(lineas) > 0);

if count(lineas(1), ";") > count(lineas(1), ",")
    sep = ";";
else
    sep = ",";
end

% Período de muestreo, p. ej. "Período de muestreo:,500 ms"
fila  = lineas(find(contains(lineas, "muestreo:"), 1));
Ts    = str2double(extract(fila, digitsPattern)) / 1000;
Ts    = Ts(1);

cab   = split(lineas(find(startsWith(lineas, "Encabezado"), 1)), sep);
D     = split(lineas(startsWith(lineas, "Datos")), sep);   % una fila por muestra

if sep == ","
    % Datos,10/11/2026,16:29:47;554,"49.125782",...
    col     = 4:numel(cab);
    nombres = erase(cab(col), '"');
    valores = str2double(erase(D(:, col), '"'));
    hora    = split(D(1, 3), ";");                         % "16:29:47" y "554"
    hms     = hora(1);
    ms      = str2double(hora(2));
else
    % Datos;10-01-2026;10:14:56;;;;;988;-6.795.430;0.000000;...
    col     = find(strlength(cab) > 0 & ~ismember(cab, ["Encabezado:" "Fecha" "Hora"]))';
    nombres = cab(col);
    valores = str2double(erase(D(:, col), ".")) / 1e6;
    hms     = D(1, 3);
    ms      = str2double(D(1, col(1) - 1));                % los ms quedaron justo antes del primer tag
end
% La fecha viene como 10/11/2026, 10-01-2026 o 9/29/2026 (mes, día, año)
inicio = datetime(replace(D(1, 2), "-", "/") + " " + hms, 'InputFormat', 'M/d/uuuu HH:mm:ss') ...
         + milliseconds(ms);

% "Program:MainProgram\SP_n" -> "SP_n"
nombres = regexprep(nombres, '^.*\\', '');

% descartar las columnas derivadas en Excel y las que vienen vacías
% (en temp_5_up y temp_5_down la columna FV_01 no trae datos)
propias = ~endsWith(nombres, "_k-1") & ~all(isnan(valores), 1)';
nombres = nombres(propias);
valores = valores(:, propias);

[~, base] = fileparts(archivo);
E.nombre = string(base);
E.Ts     = Ts;
E.inicio = inicio;
E.t      = (0:size(valores, 1) - 1)' * Ts;
E.datos  = array2table(valores, 'VariableNames', cellstr(nombres));
end
