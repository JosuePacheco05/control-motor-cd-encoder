# Control de un motor de CD con encoder: del modelo al lazo cerrado

Identificación de un motorreductor JGA25-370 con su respuesta al escalón, y prueba en el motor real de controladores P, PI, PD y PID y compensadores de adelanto, atraso y adelanto–atraso, en velocidad y en posición. MATLAB calcula el control y un Arduino Uno lee el encoder y aplica el PWM cada 10 ms.

Proyecto de Control Clásico, Ingeniería Mecatrónica, IPN UPIIH. Hecho con Eduardo Adonis Gutiérrez Rodríguez.

<p align="center">
  <img src="imagenes/montaje.jpg" width="48%" alt="Motor JGA25-370, puente H L298N, Arduino Uno y fuente de 12 V"/>
  <img src="imagenes/posicion_PD.png" width="48%" alt="Control de posición con PD: la posición real sigue a la referencia"/>
</p>

```
MATLAB (controlador) ──PWM por serie──► Arduino Uno ──► L298N ──► motor JGA25-370
        ▲                                   │
        └──── tiempo, posición, velocidad ◄─┘ encoder (495 cuentas por vuelta)
```

## Requisitos

**Hardware**

- Motorreductor JGA25-370 de 12 V, 130 RPM, 1:45, con encoder magnético de cuadratura (11 pulsos × 45 = 495 cuentas por vuelta del eje de salida)
- Arduino Uno
- Puente H L298N y fuente de 12 V

**Software**

- Arduino IDE
- MATLAB R2019b o más nuevo (usa `serialport`). No necesita toolboxes para correr las pruebas.

## Conexiones

| Arduino Uno | Va a |
|---|---|
| Pin 2 | Canal A del encoder (interrupción) |
| Pin 3 | Canal B del encoder |
| Pin 8 | IN1 del L298N |
| Pin 9 | IN2 del L298N |
| Pin 10 | ENA del L298N (PWM) |
| GND | GND del L298N y del encoder |

El L298N se alimenta con los 12 V y el motor va a OUT1 y OUT2.

## Cómo correrlo

1. Sube `arduino/motor_encoder/motor_encoder.ino` al Arduino y cierra el monitor serie.
2. En los scripts de `matlab/` cambia `nombrePuerto = "COM4"` al puerto de tu Arduino.
3. Corre los scripts en este orden:

| Paso | Script | Qué hace |
|---|---|---|
| 1 | `motorconencoder.m` | Aplica un escalón (PWM = 150, 5 s), grafica la respuesta y calcula K y τ |
| 2 | `referencia.m` | Genera y grafica la referencia de 20 s (escalón, rampa, senoidal, escalón) |
| 3 | `controladores_lazo_cerrado.m` | P, PI, PD o PID en lazo cerrado, en velocidad o posición |
| 4 | `compensadoresvelypos.m` | Adelanto, atraso o adelanto–atraso en velocidad o posición |

Cada prueba de lazo cerrado dura 20 s, grafica la referencia contra la salida real y escribe en la consola el error absoluto medio.

`PruebasVelocidad.m` y `PruebasPosicion.m` son las primeras versiones, una por lazo; `controladores_lazo_cerrado.m` las junta en un solo script.

## Qué se configura en cada script

Al inicio de `controladores_lazo_cerrado.m` y `compensadoresvelypos.m`:

```matlab
variable = "posicion";              % "velocidad" o "posicion"
controlador = "PID";                % solo en controladores_lazo_cerrado.m: "P", "PI", "PD" o "PID"
compensador = "adelanto_atraso";    % solo en compensadoresvelypos.m: "adelanto", "atraso" o "adelanto_atraso"
N = 10;                             % muestras de la media móvil (1 = sin filtro)
```

Las ganancias de cada controlador están en la sección *Ganancias de los controladores* de cada script.

## Protocolo Arduino ↔ MATLAB

- **MATLAB → Arduino:** un número entero de −255 a 255 terminado en salto de línea. El signo es el sentido de giro.
- **Arduino → MATLAB:** cada 10 ms, a 115200 baudios, una línea `tiempo_ms,cuentas,cuentas_por_segundo`, por ejemplo `1234,678,10.5`. MATLAB lo pasa a radianes con 2π / 495.

## Resultados

Modelo identificado con un escalón de 7.06 V: la velocidad se estabiliza en 10.03 rad/s y llega al 63.2 % en 0.071 s.

| | Función de transferencia |
|---|---|
| Velocidad | W(s)/V(s) = 1.4208 / (0.071 s + 1) |
| Posición | P(s)/V(s) = 1.4208 / (s (0.071 s + 1)) |

Diseño por asignación de polos para sobreimpulso menor a 5 % y asentamiento de 0.08 s: polos deseados en s = −50 ± j52.43. Error absoluto medio medido en el motor:

| Controlador | Velocidad [rad/s] | Posición [rad] |
|---|---|---|
| P | 1.355 | 0.200 |
| PI | **0.501** | 0.170 |
| PD | 5.462 | **0.095** |
| PID | 3.005 | 0.099 |
| Adelanto | 2.551 | 0.169 |
| Atraso | 2.314 | 0.340 |
| Adelanto–atraso | 2.259 | 0.251 |

En velocidad gana el PI: el término D deriva una velocidad ya ruidosa y amplifica la cuantización del encoder. En posición gana el PD, porque ahí la derivada del error es una velocidad y amortigua.

## Si algo no funciona

- **`Unable to connect to the serialport device`:** el monitor serie de Arduino sigue abierto o el puerto no es el correcto.
- **La posición crece al revés de la referencia y el lazo se dispara:** el motor está conectado al revés respecto al encoder; intercambia los cables del motor en OUT1 y OUT2.
- **Velocidad muy ruidosa:** sube `N` de la media móvil.

## Estructura

```
arduino/motor_encoder/   lee el encoder, aplica el PWM y manda los datos cada 10 ms
matlab/                  identificación, referencia, controladores y compensadores
imagenes/                montaje y gráficas de resultados
docs/reporte_control_motor_cd.pdf
```

## Documentación

El [reporte técnico](docs/reporte_control_motor_cd.pdf) tiene la identificación, el análisis de estabilidad, el cálculo de cada controlador y compensador, su discretización y todas las gráficas.
