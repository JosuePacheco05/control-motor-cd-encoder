%% ============================================================
%   COMPENSADORES EN LAZO CERRADO 
%   Motor JGA25-370 - Control de Sistemas Mecatronicos
% ============================================================

clear
clc
close all

%% ----- ELEGIR QUE PROBAR -----
% variable: "velocidad" o "posicion"
variable = "posicion";

% compensador: "adelanto"  "atraso"  "adelanto_atraso"
compensador = "adelanto_atraso";

% ----- FILTRO MEDIA MOVIL -----
% N = cuantas muestras se promedian:
%   N = 1  -> sin filtro 
%   N = 10 -> filtrado 
N =10;

%% ----- PARAMETROS DE LOS COMPENSADORES -----
if variable == "velocidad"
    adelanto = [11.20, 100, 300];
    atraso   = [3.74,  20,  2];
else  % posicion
    adelanto = [811.27, 100, 300];
    atraso   = [270.78, 20,  2];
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

%% ----- COEFICIENTES DE LA ECUACION EN DIFERENCIAS -----
function [a,b,c] = calcularCoefs(Kc, z, p, dt)
    denom = 1/dt + p;
    a = (1/dt)/denom;
    b = (Kc/dt + Kc*z)/denom;
    c = (-Kc/dt)/denom;
end

usarDosEtapas = false;

if compensador == "adelanto"
    [a1,b1,c1] = calcularCoefs(adelanto(1), adelanto(2), adelanto(3), dt);
elseif compensador == "atraso"
    [a1,b1,c1] = calcularCoefs(atraso(1), atraso(2), atraso(3), dt);
else
    usarDosEtapas = true;
    [a1,b1,c1] = calcularCoefs(adelanto(1), adelanto(2), adelanto(3), dt);
    [a2,b2,c2] = calcularCoefs(1, atraso(2), atraso(3), dt);
end

%% ----- PARAMETROS DEL LAZO -----
duracion = 20;

e1_ant = 0; u1_ant = 0;
e2_ant = 0; u2_ant = 0;
posicionInicial = [];

% buffer para la media movil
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
        buffer(end+1) = salidaCruda;
        if length(buffer) > N
            buffer(1) = [];
        end
        salida = mean(buffer);

        % ---- 3) error ----
        error = ref - salida;

        % ---- 4) compensador ----
        u1 = a1*u1_ant + b1*error + c1*e1_ant;

        if usarDosEtapas
            u = a2*u2_ant + b2*u1 + c2*e2_ant;
            e2_ant = u1;  u2_ant = u;
        else
            u = u1;
        end

        e1_ant = error;  u1_ant = u1;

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
title("Compensador " + compensador + " - " + variable + " (media movil N=" + N + ")")

subplot(2,1,2)
plot(tiempo, uGuardada, 'b')
grid on
xlabel('Tiempo [s]')
ylabel('Voltaje de control [V]')
title('Senal de control')

%% ----- ERROR PROMEDIO -----
errorMedio = mean(abs(refGuardada - salidaGuardada));
fprintf("Compensador: %s (%s) con media movil N=%d\n", compensador, variable, N)
fprintf("Error absoluto medio: %.3f\n", errorMedio)