; ============================================================
; lab6_modos.asm
; Demostración de Modos de Direccionamiento x86 — NASM
; Autor   : Torres
; Materia : Arquitectura de Computadores - Unidad 6
; Compilar: nasm -f bin lab6_modos.asm -o lab6_modos.com
; Ejecutar: lab6_modos.com  (dentro de DOSBox)
; ============================================================

org 100h        ; Offset de inicio .COM (PSP ocupa 0x00-0xFF)

; ════════════════════════════════════════════════════════════
; SECCIÓN DE DATOS
; ════════════════════════════════════════════════════════════
jmp inicio      ; Saltar sobre los datos hacia el código

; Array de 5 enteros de 16 bits
; En memoria (little-endian):
;   array[0]=10 → 0A 00
;   array[1]=20 → 14 00
;   array[2]=30 → 1E 00
;   array[3]=40 → 28 00
;   array[4]=50 → 32 00
array    dw 10, 20, 30, 40, 50

; Registro de estudiante (struct de 3 campos de 16 bits)
nota1    dw 85       ; 0x0055 — offset 0 del struct
nota2    dw 73       ; 0x0049 — offset 2 del struct
promedio dw 0        ; 0x0000 — offset 4, se calculará en ejecución

; Variable simple para modo directo
var_x    dw 0FFFFh   ; valor inicial = 65535

; Tabla hexadecimal para XLAT (referencia de modo inmediato)
tabla_hex db 30h,31h,32h,33h,34h,35h,36h,37h
          db 38h,39h,41h,42h,43h,44h,45h,46h

; ════════════════════════════════════════════════════════════
; CÓDIGO PRINCIPAL
; ════════════════════════════════════════════════════════════
inicio:

; ────────────────────────────────────────────────────────────
; MODO 1: INMEDIATO
;   El operando es una constante embebida en el opcode.
;   Dirección efectiva: NO APLICA — el dato ES parte de la
;   instrucción. DEBUG→U muestra el valor literal.
;   Fórmula: Operando = constante_en_instrucción
; ────────────────────────────────────────────────────────────

    MOV ax, 100         ; AX = 100 (0x64)  — opcode: B8 64 00
    MOV bx, 0A5h        ; BX = 0xA5 = 165  — opcode: BB A5 00
    ADD cx, 55          ; CX += 55 (0x37)  — inmediato aritmético
    AND dx, 00FFh       ; DX &= 0x00FF     — máscara inmediata

    ; DEBUG Checkpoint 1 — comando U:
    ; "MOV AX,0064" → el valor 64h viaja dentro del opcode
    ; No se activa el bus de datos hacia memoria

; ────────────────────────────────────────────────────────────
; MODO 2: DIRECTO
;   La instrucción contiene la dirección absoluta del operando.
;   Dirección efectiva = offset_símbolo (fijo en compilación).
;   Fórmula: EA = dirección_codificada_en_instrucción
; ────────────────────────────────────────────────────────────

    MOV ax, [var_x]         ; AX ← mem[dir_var_x]  = 0FFFFh
    MOV bx, [array]         ; BX ← mem[dir_array]  = 10 (array[0])
    MOV cx, [nota1]         ; CX ← mem[dir_nota1]  = 85

    ; Escritura directa a dirección fija en memoria
    MOV [var_x], word 0     ; mem[dir_var_x] = 0 (sobrescribe var_x)

    ; DEBUG Checkpoint 1 — comando D DS:100:
    ; Observar array: 0A 00 | 14 00 | 1E 00 | 28 00 | 32 00
    ; nota1=55 00  nota2=49 00  promedio=00 00  var_x=FF FF

; ────────────────────────────────────────────────────────────
; MODO 3: INDIRECTO POR REGISTRO
;   El registro (SI/BX) contiene la dirección del operando.
;   La dirección puede cambiar en tiempo de ejecución.
;   Fórmula: EA = contenido(SI)  ó  EA = contenido(BX)
; ────────────────────────────────────────────────────────────

    ; --- Puntero a nota1 ---
    MOV si, nota1           ; SI = offset de nota1 (sin corchetes = dirección)
    MOV ax, [si]            ; AX ← mem[SI] = 85   (desreferencia del puntero)

    ; --- Redirigir puntero a nota2 ---
    MOV si, nota2           ; SI = offset de nota2 (misma instrucción, SI distinto)
    MOV bx, [si]            ; BX ← mem[SI] = 73

    ; --- Calcular y guardar promedio vía puntero ---
    ADD ax, bx              ; AX = 85 + 73 = 158
    SHR ax, 1               ; AX = 158 >> 1 = 79  (división entera por 2)
    MOV si, promedio        ; SI = offset de promedio
    MOV [si], ax            ; mem[SI] = 79  (escritura indirecta)

    ; DEBUG Checkpoint 2 — trazado T paso a paso:
    ; Antes "MOV si,nota1"  → SI = 0000
    ; Después               → SI = offset_nota1 (ej. 010Ch)
    ; Después "MOV ax,[si]" → AX = 0055h (85 decimal)
    ; D DS:offset_promedio  → 4F 00 (79 decimal en little-endian)

; ────────────────────────────────────────────────────────────
; MODO 4: INDEXADO (BASE + ÍNDICE + DESPLAZAMIENTO)
;   Dirección efectiva = BX + SI [+ desplazamiento_fijo]
;   Ideal para arrays y structs con campos fijos.
;   Fórmula: EA = Base(BX) + Índice(SI) [+ disp]
; ────────────────────────────────────────────────────────────

    ; --- Acceso a elemento específico: array[2] = 30 ---
    ; EA = BX(base) + SI(índice en bytes)
    ; SI = índice_lógico * sizeof(word) = 2 * 2 = 4
    MOV bx, array           ; BX = dirección base del array
    MOV si, 4               ; SI = desplazamiento al tercer elemento
    MOV ax, [bx + si]       ; AX ← mem[BX+SI] = array[2] = 30

    ; --- Suma acumulada: recorrido DIRECTO (array[0] → array[4]) ---
    ; EA varía: BX fijo, SI incrementa 2 en 2
    XOR ax, ax              ; AX = 0 (acumulador)
    MOV bx, array           ; BX = dirección base
    MOV cx, 5               ; CX = número de elementos (LOOP usa CX)
    XOR si, si              ; SI = 0 (índice de bytes, inicio)

.bucle_array:
    ADD ax, [bx + si]       ; AX += mem[BX+SI]  — EA cambia cada iteración
    ADD si, 2               ; SI += 2 (avanzar un word = 2 bytes)
    LOOP .bucle_array
    ; Resultado esperado: AX = 10+20+30+40+50 = 150 = 0x0096

    ; --- Acceso a campos de struct con desplazamiento fijo ---
    ; nota1, nota2 y promedio son contiguos en memoria
    MOV bx, nota1           ; BX = base del struct
    MOV ax, [bx]            ; AX = nota1    = 85  (EA = BX + 0)
    MOV cx, [bx + 2]        ; CX = nota2    = 73  (EA = BX + 2)
    MOV dx, [bx + 4]        ; DX = promedio = 79  (EA = BX + 4)

    ; DEBUG Checkpoint 3:
    ; Trazar .bucle_array → AX: 10→30→60→100→150
    ; Al salir del bucle: AX = 0096h = 150 decimal ✓

    ; --- EXTENSIÓN: Recorrido INVERSO (array[4] → array[0]) ---
    ; SI empieza en 8 (último word) y decrementa de 2 en 2
    XOR ax, ax              ; AX = 0 (reiniciar acumulador)
    MOV bx, array           ; BX = dirección base
    MOV cx, 5               ; CX = número de elementos
    MOV si, 8               ; SI = (5-1)*2 = 8 → apunta a array[4]

.bucle_inverso:
    ADD ax, [bx + si]       ; AX += mem[BX+SI] (orden: 50,40,30,20,10)
    SUB si, 2               ; SI -= 2 (retroceder un word)
    LOOP .bucle_inverso
    ; Resultado: AX = 50+40+30+20+10 = 150 = 0x0096 (misma suma)

; ────────────────────────────────────────────────────────────
; FIN DEL PROGRAMA
; ────────────────────────────────────────────────────────────
    INT 20h                 ; Retornar al sistema DOS

; ============================================================
; RESUMEN DE MODOS — para referencia rápida en el README
;
; MODO 1 INMEDIATO   → EA: no aplica | dato en opcode
; MODO 2 DIRECTO     → EA = offset_simbolo (fijo, en opcode)
; MODO 3 INDIRECTO   → EA = contenido(SI) o contenido(BX)
; MODO 4 INDEXADO    → EA = BX + SI [+ desplazamiento]
; ============================================================
