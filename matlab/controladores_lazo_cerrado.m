%% ============================================================
%   CONTROLADORES EN LAZO CERRADO 
%   Motor JGA25-370 - Control de Sistemas Mecatronicos
% ============================================================

clear
clc
close all

%% ----- ELEGIR QUE PROBAR -----
% variable: "velocidad" o "posicion"
variable = "posicion";

% controlador: "P"  "PI"  "PD"  "PID"
controlador = "PID"

% ----- FILTRO MEDIA MOVIL -----
% N = cuantas muestras se promedian:
%   N = 1  -> sin filtro 
%   N = 10 -> filtrado 
N = 10;

%% ----- GANANCIAS DE LOS CONTROLADORES -----
if variable == "velocidad"
    Kp = 1.795;
    Ki = 25.28;
    Kd = 0.127;
else  % posicion
    Kp = 262.32;
    Ki = 43.72;
    Kd = 18.36;
end

if controlador == "P"
    Ki = 0;  Kd = 0;
elseif controlador == "PI"
    Kd = 0;
elseif controlador == "PD"
    Ki = 0;
end

%% ----- DATOS DEL MOTOR Y CONEXION -----
nombrePuerto = "COM4";
voltajeFuente = 12;
cuentasPorVuelta = 495;
dt = 0.01;

arduino = serialport(nombrePuerto, 115200);
configureTerminator(arduino, "LF");
pause(2)
flush(arduino)

%% ----- PARAMETROS DEL LAZO -----
duracion = 20;

integral = 0;
errorAnterior = 0;
posicionInicial = [];

% buffer para la media movil (guarda las ultimas N lecturas)
buffer = [];

tiempo = [];
refGuardada = [];
salidaGuardada = [];
uGuardada = [];

%% ----- LAZO DE CONTROL -----
flush(arduino)
cronometro = tic;

while toc(cronometro) < duracion

    t = toc(cronometro);

    % ---- 1) referencia ----
    if variable == "velocidad"
        if t < 5
            ref = 5;
        elseif t < 10
            ref = 5 + (t-5);
        elseif t < 15
            ref = 7 + 2*sin(2*pi*0.5*(t-10));
        else
            ref = 3;
        end
    else
        if t < 5
            ref = pi/2;
        elseif t < 10
            ref = pi/2 + 0.5*(t-5);
        elseif t < 15
            ref = 4 + sin(2*pi*0.25*(t-10));
        else
            ref = pi;
        end
    end

    % ---- 2) leer la salida del motor ----
    linea = readline(arduino);
    partes = split(linea, ",");
    numeros = str2double(partes);

    if numel(numeros) == 3 && all(~isnan(numeros))

        if variable == "velocidad"
            salidaCruda = numeros(3) * 2*pi / cuentasPorVuelta;   % rad/s
        else
            posCruda = numeros(2) * 2*pi / cuentasPorVuelta;      % rad
            if isempty(posicionInicial)
                posicionInicial = posCruda;
            end
            salidaCruda = posCruda - posicionInicial;
        end

        % ---- FILTRO MEDIA MOVIL ----
        % meto la lectura nueva al buffer
        buffer(end+1) = salidaCruda;
        % si el buffer ya tiene mas de N, quito la mas vieja
        if length(buffer) > N
            buffer(1) = [];
        end
        % la salida filtrada es el promedio del buffer
        salida = mean(buffer);

        % ---- 3) error ----
        error = ref - salida;

        % ---- 4) controlador ----
        integral = integral + error*dt;
        derivada = (error - errorAnterior)/dt;
        u = Kp*error + Ki*integral + Kd*derivada;

        if u > 12,  u = 12;  end
        if u < -12, u = -12; end

        % ---- 5) voltaje a PWM ----
        pwm = round(u * 255 / voltajeFuente);
        if pwm > 255,  pwm = 255;  end
        if pwm < -255, pwm = -255; end
        writeline(arduino, string(pwm));

        tiempo(end+1)         = t;
        refGuardada(end+1)    = ref;
        salidaGuardada(end+1) = salida;
        uGuardada(end+1)      = u;

        errorAnterior = error;
    end
end

writeline(arduino, "0")
clear arduino

%% ----- GRAFICAS -----
figure

subplot(2,1,1)
plot(tiempo, refGuardada, 'k--', 'LineWidth', 1.2)
hold on
if variable == "velocidad"
    plot(tiempo, salidaGuardada, 'r', 'LineWidth', 1)
    ylabel('Velocidad [rad/s]')
else
    plot(tiempo, salidaGuardada, 'b', 'LineWidth', 1)
    ylabel('Posicion [rad]')
end
grid on
legend('Referencia', 'Salida filtrada', 'Location', 'best')
xlabel('Tiempo [s]')
title("Controlador " + controlador + " - " + variable + " (media movil N=" + N + ")")

subplot(2,1,2)
plot(tiempo, uGuardada, 'b')
grid on
xlabel('Tiempo [s]')
ylabel('Voltaje de control [V]')
title('Senal de control')

%% ----- ERROR PROMEDIO -----
errorMedio = mean(abs(refGuardada - salidaGuardada));
fprintf("Controlador: %s (%s) con media movil N=%d\n", controlador, variable, N)
fprintf("Error absoluto medio: %.3f\n", errorMedio)