%   CONTROL DE POSICION EN LAZO CERRADO
clear
clc
close all

%% ELEGIR QUE CONTROLADOR PROBAR 
% opciones: "P"  "PI"  "PD"  "PID"
tipo = "PID";

% ganancias de posicion (del reporte)
Kp = 26.32;
Ki = 4.72;
Kd = 1.36;

% segun el tipo, apagamos los terminos que no se usan
if tipo == "P"
    Ki = 0;  Kd = 0;
elseif tipo == "PI"
    Kd = 0;
elseif tipo == "PD"
    Ki = 0;
end

%% DATOS DEL MOTOR Y CONEXION 
nombrePuerto = "COM4";
voltajeFuente = 12;
cuentasPorVuelta = 495;

arduino = serialport(nombrePuerto, 115200);
configureTerminator(arduino, "LF");
pause(2)
flush(arduino)

%% PARAMETROS DEL LAZO
duracion = 20;
dt = 0.01;

integral = 0;
errorAnterior = 0;

% posicion inicial en cero.
posicionInicial = [];

tiempo = [];
refGuardada = [];
posGuardada = [];
uGuardada = [];

%% LAZO DE CONTROL 
flush(arduino)
cronometro = tic;

while toc(cronometro) < duracion

    t = toc(cronometro);

    % 1) referencia de posicion en este instante (rad) 
    if t < 5
        ref = pi/2;
    elseif t < 10
        ref = pi/2 + 0.5*(t-5);
    elseif t < 15
        ref = 4 + sin(2*pi*0.25*(t-10));
    else
        ref = pi;
    end

    % 2) leer la posicion real del motor 
    linea = readline(arduino);
    partes = split(linea, ",");
    numeros = str2double(partes);

    if numel(numeros) == 3 && all(~isnan(numeros))
        posicionCruda = numeros(2) * 2*pi / cuentasPorVuelta;   % rad

        % primera lectura como cero
        if isempty(posicionInicial)
            posicionInicial = posicionCruda;
        end
        posicion = posicionCruda - posicionInicial;

        % 3) error 
        error = ref - posicion;

        % 4) controlador 
        integral = integral + error*dt;
        derivada = (error - errorAnterior)/dt;
        u = Kp*error + Ki*integral + Kd*derivada;

        % saturar +-12 V
        if u > 12,  u = 12;  end
        if u < -12, u = -12; end

        % 5) voltaje a PWM y mandar 
        pwm = round(u * 255 / voltajeFuente);
        if pwm > 255,  pwm = 255;  end
        if pwm < -255, pwm = -255; end
        writeline(arduino, string(pwm));

        %  guardar 
        tiempo(end+1)      = t;
        refGuardada(end+1) = ref;
        posGuardada(end+1) = posicion;
        uGuardada(end+1)   = u;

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
plot(tiempo, posGuardada, 'b', 'LineWidth', 1)
grid on
legend('Referencia', 'Posicion real', 'Location', 'best')
xlabel('Tiempo [s]')
ylabel('Posicion [rad]')
title("Control de posicion - " + tipo)

subplot(2,1,2)
plot(tiempo, uGuardada, 'b')
grid on
xlabel('Tiempo [s]')
ylabel('Voltaje de control [V]')
title('Senal de control')

%% ----- ERROR PROMEDIO -----
errorMedio = mean(abs(refGuardada - posGuardada));
fprintf("Controlador: %s\n", tipo)
fprintf("Error absoluto medio: %.3f rad\n", errorMedio)