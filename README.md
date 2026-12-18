# Control de un motor de CD con encoder: del modelo al lazo cerrado

Proyecto completo de control clásico sobre un motor real: se **identificó** el modelo de un motorreductor JGA25-370 a partir de su respuesta al escalón, se analizó su estabilidad, se **diseñaron por asignación de polos** controladores P, PI, PD y PID y compensadores de adelanto, atraso y adelanto–atraso, y se **probaron todos en lazo cerrado** con la misma señal de referencia, en velocidad y en posición.

Proyecto de Control Clásico, Ingeniería Mecatrónica, IPN UPIIH. Hecho con Eduardo Adonis Gutiérrez Rodríguez.

<p align="center">
  <img src="imagenes/montaje.jpg" width="48%" alt="Motor JGA25-370, puente H L298N, Arduino Uno y fuente de 12 V"/>
  <img src="imagenes/posicion_PD.png" width="48%" alt="Control de posición con PD: la posición real sigue a la referencia"/>
</p>

## Montaje

- Motorreductor **JGA25-370** (12 V, 130 RPM, 1:45) con encoder magnético de cuadratura de 11 pulsos: 11 × 45 = **495 cuentas por vuelta** del eje de salida.
- **Arduino Uno:** lee el encoder con interrupciones y aplica el PWM.
- **Puente H L298N** a 12 V como etapa de potencia.
- **MATLAB** calcula el control: cada 10 ms manda el PWM por serie y recibe tiempo, posición y velocidad.

## Modelo identificado

<p align="center">
  <img src="imagenes/respuesta_escalon.png" width="45%" alt="Respuesta al escalón: la posición crece como rampa y la velocidad se estabiliza"/>
</p>

Con un escalón de 7.06 V (PWM = 150) la velocidad se estabiliza en 10.03 rad/s y alcanza el 63.2 % en 0.071 s, así que el motor se comporta como un sistema de primer orden:

| | Función de transferencia | Polos | Estabilidad |
|---|---|---|---|
| Velocidad | W(s)/V(s) = 1.4208 / (0.071 s + 1) | −14.08 | Estable |
| Posición | P(s)/V(s) = 1.4208 / (s (0.071 s + 1)) | 0, −14.08 | Marginalmente estable |

## Diseño

Especificaciones: sobreimpulso menor a 5 % y tiempo de asentamiento de 0.08 s, que dan ζ = 0.69, ωn = 72.45 rad/s y polos deseados en **s = −50 ± j52.43**. Con ellos se calcularon los cuatro controladores PID y los tres compensadores para cada lazo; los compensadores se implementaron como ecuaciones en diferencias con la aproximación de Euler.

<p align="center">
  <img src="imagenes/senal_referencia.png" width="45%" alt="Señal de referencia con escalones, rampa y senoidal"/>
</p>

Todas las pruebas usan la misma referencia de 20 s, con tramos de escalón, rampa y senoidal, para poder comparar.

## Resultados

Error absoluto medio de cada controlador, medido en el motor:

| Controlador | Velocidad [rad/s] | Posición [rad] |
|---|---|---|
| P | 1.355 | 0.200 |
| PI | **0.501** | 0.170 |
| PD | 5.462 | **0.095** |
| PID | 3.005 | 0.099 |
| Adelanto | 2.551 | 0.169 |
| Atraso | 2.314 | 0.340 |
| Adelanto–atraso | 2.259 | 0.251 |

<p align="center">
  <img src="imagenes/velocidad_PI.png" width="48%" alt="Control de velocidad con PI"/>
  <img src="imagenes/adelanto_posicion.png" width="48%" alt="Compensador de adelanto en posición"/>
</p>

- **Velocidad: gana el PI.** El término derivativo empeora todo: la derivada del error de velocidad es una aceleración, y amplifica el ruido de cuantización del encoder.
- **Posición: gana el PD**, casi empatado con el PID. Aquí la derivada del error es una velocidad, así que el término D aporta amortiguamiento útil.

## Archivos

| Archivo | Qué hace |
|---|---|
| [`arduino/motor_encoder/motor_encoder.ino`](arduino/motor_encoder/motor_encoder.ino) | Lee el encoder, aplica el PWM que manda MATLAB y regresa tiempo, posición y velocidad cada 10 ms |
| [`matlab/motorconencoder.m`](matlab/motorconencoder.m) | Prueba de escalón e identificación del modelo |
| [`matlab/referencia.m`](matlab/referencia.m) | Genera la señal de referencia |
| [`matlab/PruebasVelocidad.m`](matlab/PruebasVelocidad.m) · [`PruebasPosicion.m`](matlab/PruebasPosicion.m) | P, PI, PD y PID en lazo cerrado |
| [`matlab/controladores_lazo_cerrado.m`](matlab/controladores_lazo_cerrado.m) | Versión unificada: velocidad o posición, cualquier controlador y filtro de media móvil opcional |
| [`matlab/compensadoresvelypos.m`](matlab/compensadoresvelypos.m) | Compensadores de adelanto, atraso y adelanto–atraso |
| [`docs/reporte_control_motor_cd.pdf`](docs/reporte_control_motor_cd.pdf) | Reporte técnico con el desarrollo completo |

Para correrlo: carga el sketch en el Arduino y cambia `nombrePuerto = "COM4"` en los scripts al puerto de tu placa.
