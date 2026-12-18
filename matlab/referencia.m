%   SENAL DE REFERENCIA 
clear
clc
close all

% vector de tiempo de 0 a 20 segundos
t = 0:0.01:20;

% REFERENCIA DE VELOCIDAD (rad/s) 
w_ref = zeros(size(t));
for i = 1:length(t)
    if t(i) < 5
        w_ref(i) = 5;                                   % escalon
    elseif t(i) < 10
        w_ref(i) = 5 + (t(i)-5);                        % rampa
    elseif t(i) < 15
        w_ref(i) = 7 + 2*sin(2*pi*0.5*(t(i)-10));       % senoidal
    else
        w_ref(i) = 3;                                   % escalon
    end
end

% REFERENCIA DE POSICION (rad)
p_ref = zeros(size(t));
for i = 1:length(t)
    if t(i) < 5
        p_ref(i) = pi/2;                                % escalon
    elseif t(i) < 10
        p_ref(i) = pi/2 + 0.5*(t(i)-5);                 % rampa
    elseif t(i) < 15
        p_ref(i) = 4 + sin(2*pi*0.25*(t(i)-10));        % senoidal
    else
        p_ref(i) = pi;                                  % escalon
    end
end

% GRAFICAS 
figure

subplot(2,1,1)
plot(t, p_ref, 'b', 'LineWidth', 1.5)
grid on
xlabel('Tiempo [s]')
ylabel('Posicion [rad]')
title('Senal de referencia - Posicion')

subplot(2,1,2)
plot(t, w_ref, 'r', 'LineWidth', 1.5)
grid on
xlabel('Tiempo [s]')
ylabel('Velocidad [rad/s]')
title('Senal de referencia - Velocidad')

