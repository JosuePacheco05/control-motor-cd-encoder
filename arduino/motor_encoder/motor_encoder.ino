
//   CONTROL MOTOR CD
// ----- PINES -----
int pinEncoderA = 2;    
int pinEncoderB = 3;    
int pinDireccion1 = 8; 
int pinDireccion2 = 9;  
int pinVelocidad = 10; 

// ----- VARIABLES DEL ENCODER -----
volatile long posicion = 0;   
long posicionAnterior = 0;  

// ----- VARIABLES DE TIEMPO -----
unsigned long tiempoAnterior = 0;   // milisegundo de la medicion pasada
int periodoMuestreo = 10;           // cada cuanto medimos (ms)

// ----- VARIABLE DEL MOTOR -----
int senalPWM = 0;   // lo que nos manda MATLAB, de -255 a 255


void setup() {
  // pines del encoder 
  pinMode(pinEncoderA, INPUT_PULLUP);
  pinMode(pinEncoderB, INPUT_PULLUP);

  // pines del puente H 
  pinMode(pinDireccion1, OUTPUT);
  pinMode(pinDireccion2, OUTPUT);
  pinMode(pinVelocidad, OUTPUT);

  // cada vez que el canal A suba, se ejecuta la funcion contarPulsos
  attachInterrupt(digitalPinToInterrupt(pinEncoderA), contarPulsos, RISING);

  Serial.begin(115200);   // iniciar comunicacion con MATLAB
  moverMotor(0);          // motor detenido
}

void loop() {

  // ----- 1) revisar si MATLAB nos mando un valor -----
  if (Serial.available() > 0) {
    senalPWM = Serial.parseInt();          // leer el numero
    while (Serial.available() > 0) {       // limpiar lo que sobra
      Serial.read();
    }
    if (senalPWM > 255)  senalPWM = 255;   // limite
    if (senalPWM < -255) senalPWM = -255;
    moverMotor(senalPWM);
  }

  // cada 10 ms medir y mandar datos 
  unsigned long tiempoActual = millis();

  if (tiempoActual - tiempoAnterior >= periodoMuestreo) {

    
    long posicionActual;
    noInterrupts();
    posicionActual = posicion;
    interrupts();

    // velocidad = cambio de posicion / cambio de tiempo
    // (x1000 para pasar de milisegundos a segundos)
    float velocidad = (float)(posicionActual - posicionAnterior) * 1000.0;
    velocidad = velocidad / (float)(tiempoActual - tiempoAnterior);

    // mandar a MATLAB: tiempo , posicion , velocidad
    Serial.print(tiempoActual);
    Serial.print(",");
    Serial.print(posicionActual);
    Serial.print(",");
    Serial.println(velocidad);

    
    posicionAnterior = posicionActual;
    tiempoAnterior = tiempoActual;
  }
}

void contarPulsos() {
  if (digitalRead(pinEncoderB) == HIGH) {
    posicion = posicion + 1;//   Si el canal B esta en alto, gira para un lado (suma)
  } else {
    posicion = posicion - 1;//   si esta en bajo, gira para el otro (resta)
  }
}

//   Mueve el motor.

void moverMotor(int valor) {
  if (valor >= 0) {
    digitalWrite(pinDireccion1, HIGH);
    digitalWrite(pinDireccion2, LOW);
    analogWrite(pinVelocidad, valor);
  } else {
    digitalWrite(pinDireccion1, LOW);
    digitalWrite(pinDireccion2, HIGH);
    analogWrite(pinVelocidad, -valor);
  }
}
