%   CONTROL MOTOR CD para funcion de transfe
clear
clc
close all

%% DATOS DE NUESTRO MOTOR 
nombrePuerto = "COM4";     % puerto 
voltajeFuente = 12;        
cuentasPorVuelta = 495;    % (hoja de datos)

%%  ARDUINO 
arduino = serialport(nombrePuerto, 115200);
configureTerminator(arduino, "LF");
pause(2)         % esperar a  el arduino
flush(arduino)   % limpiar el buffer

%% EXPERIMENTO: ESCALON
valorPWM = 150;                                     % PWM que aplicamos (0 a 255)
voltajeAplicado = voltajeFuente * valorPWM / 255;   % su voltaje equivalente
duracion = 5;                                       % seg que dura la prueba

writeline(arduino, string(valorPWM))                % arrancar el motor

% listas vacias para ir guardando
tiempo = [];
posicion = [];
velocidad = [];

cronometro = tic;
while toc(cronometro) < duracion

    % leectura de lineas del arduino: "1234,678,10.5"
    linea = readline(arduino);

    % partir el texto por las comas
    partes = split(linea, ",");

    % convertir el texto en numeros
    numeros = str2double(partes);

    % guardar solo si llegaron los 3 numeros bien
    if numel(numeros) == 3 && all(~isnan(numeros))
        tiempo(end+1)    = numeros(1) / 1000;                     % ms a segundos
        posicion(end+1)  = numeros(2) * 2*pi / cuentasPorVuelta;  % a radianes
        velocidad(end+1) = numeros(3) * 2*pi / cuentasPorVuelta;  % a rad/s
    end
end

writeline(arduino, "0")        % detener el motor
clear arduino                  

tiempo = tiempo - tiempo(1);   % que el tiempo empiece en cero

%% ----- GRAFICAS -----
figure

subplot(2,1,1)
plot(tiempo, posicion, "b")
grid on
xlabel("Tiempo [s]")
ylabel("Posicion [rad]")
title("Respuesta al escalon - Posicion")

subplot(2,1,2)
plot(tiempo, velocidad, "r")
grid on
xlabel("Tiempo [s]")
ylabel("Velocidad [rad/s]")
title("Respuesta al escalon - Velocidad")

%% ----- FUNCION DE TRANSFERENCIA -----
% vel primer orden:  K / (tau*s + 1)

% ---- velocidad final ----
% sumamos las velocidades del tramo estable (tiempo mayor a 3 seg)
% y sacamos el promedio, para quitar el ruido
suma = 0;
cuantos = 0;
for i = 1:length(tiempo)
    if tiempo(i) > 3
        suma = suma + velocidad(i);
        cuantos = cuantos + 1;
    end
end
velocidadFinal = suma / cuantos;

% ---- ganancia K ----
% velocidad final entre el voltaje que aplicamos
K = velocidadFinal / voltajeAplicado;

% ---- constante de tiempo tau ----
% es el tiempo en que la velocidad llega al 63% del valor final
umbral = 0.632 * velocidadFinal;
tau = 0;
for i = 1:length(velocidad)
    if velocidad(i) >= umbral
        tau = tiempo(i);   % guardamos el tiempo del primer cruce
        break              % y salimos del for
    end
end

% ---- mostrar resultados ----
disp("Velocidad final (rad/s):")
disp(velocidadFinal)
disp("K (rad/s por volt):")
disp(K)
disp("tau (segundos):")
disp(tau)