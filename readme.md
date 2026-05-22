# Pong en VHDL con Salida VGA

Implementación del juego **Pong** desarrollada en **VHDL** para FPGA, utilizando salida **VGA** para visualización en monitor, control mediante botones físicos y módulos independientes para la lógica del juego, sincronización de video, marcador y temporizador.

---

## Descripción

El proyecto implementa una versión del clásico juego **Pong** donde dos jugadores controlan barras laterales para devolver la pelota.

Inicialmente el diseño estaba pensado para mostrarse en matrices LED, pero posteriormente fue adaptado para utilizar el protocolo **VGA**, permitiendo la visualización del juego en un monitor.

### Características implementadas

- Control de dos jugadores mediante botones.
- Movimiento independiente de barras y pelota.
- Rebotes contra barras y límites de pantalla.
- Máquina de estados para controlar trayectorias de la pelota.
- Marcador para ambos jugadores.
- Temporizador de partida.
- Salida VGA.
- Visualización de tiempo y marcador mediante displays de 7 segmentos.

---

## Arquitectura general

```text
                    +------------------+
                    | Control Barra    |
Botones ----------> | Jugador Izq      |
                    +------------------+

                    +------------------+
                    | Control Barra    |
Botones ----------> | Jugador Der      |
                    +------------------+

                             |
                             v

                    +------------------+
                    | Control Pelota   |
                    +------------------+

                             |
                             v

                    +------------------+
                    | Estado del Juego |
                    +------------------+

                      |           |
                      |           |
                      v           v

              +-------------+   +--------------+
              | Marcador    |   | Temporizador |
              +-------------+   +--------------+

                             |
                             v

                    +------------------+
                    | Generador Imagen |
                    +------------------+

                             |
                             v

                           VGA
```

---

## Componentes principales

### Control de barras

Cada jugador controla una barra mediante dos botones:

- **Subir**
- **Bajar**

Las barras mantienen límites verticales para evitar salir de pantalla.

Rango de movimiento:

```text
Superior: 0 – 420
Inferior: 60 – 480
```

---

### Control de pelota

La pelota mantiene límites para restringir su movimiento dentro del área visible:

```text
Límite superior : 0 – 470
Límite inferior : 10 – 480
Límite izquierdo: 0 – 630
Límite derecho  : 10 – 640
```

La trayectoria es controlada mediante una **máquina de estados**, permitiendo los siguientes movimientos:

- Arriba → Derecha
- Arriba → Izquierda
- Abajo → Derecha
- Abajo → Izquierda

Además controla:

- Rebotes con barras
- Rebotes con límites
- Reinicio de posición
- Detección de ganador
- Actualización del marcador

---

### Marcador y reloj

#### Marcador

El sistema incorpora marcador independiente para ambos jugadores:

**Jugador izquierdo**

- Decenas
- Unidades

**Jugador derecho**

- Decenas
- Unidades

Visualizados mediante displays de **7 segmentos**.

#### Temporizador

Implementado mediante un reloj de **1 Hz** y mostrado en displays independientes.

---

## Frecuencias utilizadas

| Módulo | Frecuencia |
|---------|------------|
| Movimiento de barras | 250 Hz |
| Movimiento de pelota | 280 Hz |
| Temporizador | 1 Hz |
| VGA | 25 MHz |

---

## Salida VGA

El proyecto implementa sincronización VGA mediante:

- `h_sync`
- `v_sync`
- `display_enable`

Resolución utilizada:

```text
Columnas: 0 – 799
Filas:    0 – 524
```

El generador de imagen dibuja:

- Barras
- Pelota
- Área de juego

---

## Requisitos

### Hardware

- FPGA compatible con VHDL
- Monitor con entrada VGA
- Botones físicos para el control de jugadores
- Displays de 7 segmentos

### Software

- Herramienta de síntesis compatible con VHDL
- Simulador VHDL (opcional)

---

## Estructura del proyecto

```text
├── control_barra/
├── control_pelota/
├── control_marcador/
├── control_reloj/
├── sincronizador_vga/
├── generador_imagen/
├── divisor_frecuencia/
└── top_level/
```

> La estructura puede variar dependiendo de la organización final del proyecto.

---

## Autores

- Marco Antonio Torres Martínez
- Carlos Castelán Ramos