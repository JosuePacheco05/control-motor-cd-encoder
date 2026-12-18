%   CONTROL DE VELOCIDAD EN LAZO CERRADO
clear
clc
close all

%% -ELEGIR QUE CONTROLADOR PROBAR 
% opciones: "P"  "PI"  "PD"  "PID"
tipo = "PID";

% ganancias de velocidad (del reporte)
Kp = 1.795;
Ki = 2.28;
Kd = 0.127;

% segun el tipo, apagamos los terminos que no se usan
if tipo == "P"
    Ki = 0;  Kd = 0;
elseif tipo == "PI"
    Kd = 0;
elseif tipo == "PD"
    Ki = 0;
end
% si es "PID" se usan los tres

%% DATOS DEL MOTOR Y CONEXION 
nombrePuerto = "COM4";
voltajeFuente = 12;
cuentasPorVuelta = 495;

arduino = serialport(nombrePuerto, 115200);
configureTerminator(arduino, "LF");
pause(2)
flush(arduino)

%% PARAMETROS DEL LAZO 
duracion = 20;        % la senal de referencia dura 20 s
dt = 0.01;            % periodo de control (10 ms, igual que el arduino)

% variables del controlador
integral = 0;         % acumulador de la parte integral
errorAnterior = 0;    % para la parte derivativa

% listas para guardar
tiempo = [];
refGuardada = [];
velGuardada = [];
uGuardada = [];

%% LAZO DE CONTROL 
flush(arduino)
cronometro = tic;
tAnterior = 0;

while toc(cronometro) < duracion

    t = toc(cronometro);

    % -1) calcular la referencia en este instante 
    % misma senal del reporte: escalon, rampa, senoidal, escalon
    if t < 5
        ref = 5;
    elseif t < 10
        ref = 5 + (t-5);
    elseif t < 15
        ref = 7 + 2*sin(2*pi*0.5*(t-10));
    else
        ref = 3;
    end

    % -2) leer la velocidad real del motor 
    linea = readline(arduino);
    partes = split(linea, ",");
    numeros = str2double(partes);

    if numel(numeros) == 3 && all(~isnan(numeros))
        velocidad = numeros(3) * 2*pi / cuentasPorVuelta;   % rad/s

        % 3) calcular el error 
        error = ref - velocidad;

        %  4) aplicar el controlador 
        integral = integral + error*dt;                % parte integral
        derivada = (error - errorAnterior)/dt;         % parte derivativa
        u = Kp*error + Ki*integral + Kd*derivada;      % voltaje de control

        % saturar entre -12 y 12 V (lo que da la fuente)
        if u > 12,  u = 12;  end
        if u < -12, u = -12; end

        % ---- 5) convertir voltaje a PWM y mandarlo ----
        pwm = round(u * 255 / voltajeFuente);
        if pwm > 255,  pwm = 255;  end
        if pwm < -255, pwm = -255; end
        writeline(arduino, string(pwm));

        % ---- guardar ----
        tiempo(end+1)      = t;
        refGuardada(end+1) = ref;
        velGuardada(end+1) = velocidad;
        uGuardada(end+1)   = u;

        errorAnterior = error;
    end
end
%FILTROPROMEDIOMOVIL
writeline(arduino, "0")     % detener el motor
clear arduino

%% ----- GRAFICAS -----
figure

subplot(2,1,1)
plot(tiempo, refGuardada, 'k--', 'LineWidth', 1.2)
hold on
plot(tiempo, velGuardada, 'r', 'LineWidth', 1)
grid on
legend('Referencia', 'Velocidad real', 'Location', 'best')
xlabel('Tiempo [s]')
ylabel('Velocidad [rad/s]')
title("Control de velocidad - " + tipo)

subplot(2,1,2)
plot(tiempo, uGuardada, 'b')
grid on
xlabel('Tiempo [s]')
ylabel('Voltaje de control [V]')
title('Senal de control')

%% ----- ERROR PROMEDIO -----
% error absoluto medio, para comparar controladores
errorMedio = mean(abs(refGuardada - velGuardada));
fprintf("Controlador: %s\n", tipo)
fprintf("Error absoluto medio: %.3f rad/s\n", errorMedio)