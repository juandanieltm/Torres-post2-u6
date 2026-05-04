# Lab 6 – Modos de Direccionamiento x86 (NASM)

**Arquitectura de Computadores · Unidad 6 · Post-Contenido 2**  
Universidad Francisco de Paula Santander · Ingeniería de Sistemas · 2026  
Autor: **Torres**

---

## Objetivo

Implementar un programa en NASM que demuestre de forma explícita y verificable cuatro modos de direccionamiento de la arquitectura x86: inmediato, directo, indirecto por registro e indexado con base, índice y desplazamiento. Para cada modo se calcula la dirección efectiva y se documenta mediante trazado en DEBUG dentro de DOSBox.

---

## Estructura del Repositorio

```
Torres-post2-u6/
├── lab6_modos.asm                        ← Código fuente NASM
├── lab6_modos.com                        ← Binario compilado (.COM DOS)
├── README.md                             ← Este archivo
└── capturas/
    ├── checkpoint1_compilacion.png
    ├── checkpoint1_dump_array.png
    ├── checkpoint1_inmediato_directo.png
    ├── checkpoint2_indirecto_traza.png
    ├── checkpoint2_promedio_escrito.png
    ├── checkpoint3_indexado_ax150.png
    └── checkpoint3_inverso_ax150.png
```

---

## Requisitos

- **DOSBox 0.74+** — carpeta montada con `MOUNT C ruta_local`
- **NASM 2.11+** para DOS (`nasm.exe` en el PATH de DOSBox)
- **DEBUG.COM** — herramienta de trazado y volcado de memoria

---

## Compilación y Ejecución

```dosbox
MOUNT C C:\Users\Torres\Torres-post2-u6
C:
nasm -f bin lab6_modos.asm -o lab6_modos.com
lab6_modos.com
```

---

## Estructura de Datos en Memoria

El programa define a partir del offset `0x103` (tras el `JMP inicio` de 3 bytes):

| Símbolo    | Offset | Valor inicial | Little-endian |
|------------|--------|---------------|---------------|
| array[0]   | 0103h  | 10            | `0A 00`       |
| array[1]   | 0105h  | 20            | `14 00`       |
| array[2]   | 0107h  | 30            | `1E 00`       |
| array[3]   | 0109h  | 40            | `28 00`       |
| array[4]   | 010Bh  | 50            | `32 00`       |
| nota1      | 010Dh  | 85            | `55 00`       |
| nota2      | 010Fh  | 73            | `49 00`       |
| promedio   | 0111h  | 0 → 79        | `00 00 → 4F 00` |
| var_x      | 0113h  | 65535         | `FF FF`       |

---

## Tabla Resumen: Modos de Direccionamiento

| # | Modo | Fórmula Dirección Efectiva | Instrucción NASM usada | Valor observado DEBUG |
|---|------|-----------------------------|------------------------|-----------------------|
| 1 | **Inmediato** | No aplica — dato en opcode | `MOV ax, 100` | `MOV AX,0064` en `U` |
| 2 | **Directo** | EA = offset\_símbolo (fijo) | `MOV ax, [var_x]` | `MOV AX,[0113]` en `U` |
| 3 | **Indirecto por registro** | EA = contenido(SI) | `MOV si, nota1` / `MOV ax, [si]` | SI=010Dh → AX=0055h |
| 4 | **Indexado** | EA = BX + SI [+ disp] | `MOV ax, [bx + si]` | AX=0096h (150 dec) |

---

## Checkpoint 1 — Compilación y Volcado de Memoria

### Compilación exitosa

```
nasm -f bin lab6_modos.asm -o lab6_modos.com
```

Sin errores ni advertencias. Binario generado: **141 bytes**.

### Volcado DEBUG (`D DS:100`)

```
19AB:0100  EB 19 0A 00 14 00 1E 00-28 00 32 00 55 00 49 00
19AB:0110  00 00 FF FF 30 31 32 33-34 35 36 37 38 39 41 42
```

Identificación de valores:
- `0103: 0A 00` → array[0] = 10
- `0105: 14 00` → array[1] = 20
- `0107: 1E 00` → array[2] = 30
- `0109: 28 00` → array[3] = 40
- `010B: 32 00` → array[4] = 50
- `010D: 55 00` → nota1 = 85
- `010F: 49 00` → nota2 = 73
- `0111: 00 00` → promedio (se llenará en ejecución)
- `0113: FF FF` → var_x = 65535

### Modo Inmediato vs Directo (comando `U`)

El comando `U 011C` muestra:
- `MOV AX,0064` → el valor 100 (0x64) está **dentro del opcode**. No hay acceso a memoria de datos.
- `MOV AX,[0113]` → la dirección `0113h` está **dentro del opcode**. La CPU la usa para leer de memoria.

Capturas: `checkpoint1_compilacion.png`, `checkpoint1_dump_array.png`, `checkpoint1_inmediato_directo.png`

---

## Checkpoint 2 — Trazado Modo Indirecto por Registro

Usando el comando `T` de DEBUG se trazaron 8 instrucciones del bloque indirecto:

| # | Instrucción | Registro modificado | Valor resultante | Observación |
|---|-------------|---------------------|------------------|-------------|
| 1 | `MOV si, nota1` | SI | 010Dh | SI apunta a nota1 |
| 2 | `MOV ax, [si]` | AX | 0055h = **85** | Desreferencia del puntero |
| 3 | `MOV si, nota2` | SI | 010Fh | SI redirigido a nota2 |
| 4 | `MOV bx, [si]` | BX | 0049h = **73** | Desreferencia del puntero |
| 5 | `ADD ax, bx` | AX | 009Eh = **158** | 85 + 73 |
| 6 | `SHR ax, 1` | AX | 004Fh = **79** | División entera por 2 |
| 7 | `MOV si, promedio` | SI | 0111h | SI apunta a promedio |
| 8 | `MOV [si], ax` | mem[0111h] | 004Fh = **79** | Escritura vía puntero |

**Verificación:** `D DS:010D` → `55 00 49 00 4F 00` (nota1=85, nota2=73, promedio=79 ✓)

Capturas: `checkpoint2_indirecto_traza.png`, `checkpoint2_promedio_escrito.png`

---

## Checkpoint 3 — Modo Indexado y Extensión Inversa

### Bucle directo (array[0] → array[4])

EA = BX + SI con BX = 0103h fijo y SI incrementando de 2 en 2:

| Iteración | SI (bytes) | EA = BX+SI | mem[EA] | AX acumulado |
|-----------|------------|------------|---------|--------------|
| 1 | 0000h | 0103h | 10 | 10 |
| 2 | 0002h | 0105h | 20 | 30 |
| 3 | 0004h | 0107h | 30 | 60 |
| 4 | 0006h | 0109h | 40 | 100 |
| 5 | 0008h | 010Bh | 50 | **150** |

**AX = 0096h = 150 decimal ✓**

### Extensión: Recorrido inverso (array[4] → array[0])

SI empieza en 8 y decrementa `-2` cada iteración:

| Iteración | SI (bytes) | EA = BX+SI | mem[EA] | AX acumulado |
|-----------|------------|------------|---------|--------------|
| 1 | 0008h | 010Bh | 50 | 50 |
| 2 | 0006h | 0109h | 40 | 90 |
| 3 | 0004h | 0107h | 30 | 120 |
| 4 | 0002h | 0105h | 20 | 140 |
| 5 | 0000h | 0103h | 10 | **150** |

**AX = 0096h = 150 decimal ✓** (misma suma, orden inverso verificado)

Capturas: `checkpoint3_indexado_ax150.png`, `checkpoint3_inverso_ax150.png`

---

## Commits del Repositorio

```
feat: estructura de datos y modos inmediato y directo
feat: modo indirecto por registro con calculo de promedio
feat: modo indexado — bucle suma acumulada AX=150
feat: recorrido inverso del array con DEC/SI
docs: README con tabla de modos, checkpoints y capturas DEBUG
```

---

## Diferencia clave entre los modos

```
INMEDIATO  →  operando viaja DENTRO de la instrucción (sin acceso a memoria de datos)
DIRECTO    →  dirección FIJA en la instrucción (accede a mem[dirección])
INDIRECTO  →  registro guarda la dirección (EA puede cambiar en runtime)
INDEXADO   →  EA = BX + SI [+ desplazamiento] (ideal para arrays y structs)
```
