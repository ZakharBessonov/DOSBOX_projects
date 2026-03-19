.286
.model tiny
.code
org 100h

POP_KEY     equ 0ch                     ; прерывание будет срабатывать при нажатии - или _
locals @@

EXTRN  MoveRegisterToTextRegister:NEAR
EXTRN  FillOutDrawAndSaveBuffer:NEAR
EXTRN  DrawFrameInVideoMemory:NEAR
EXTRN  DeleteFrameAndFreeBuffers:NEAR
EXTRN  CompareAndUpdatesBuffers:NEAR
EXTRN  SetColorsOfFrame:NEAR
EXTRN  EndOfInt:BYTE

PUBLIC SaveBuffer
PUBLIC DrawBuffer
PUBLIC TextRegisters
PUBLIC NumRegisters

;-------------------------------------------------------------------------------------
; SaveOtherRegisters - macro for find out values of registers
;-------------------------------------------------------------------------------------
SaveOtherRegisters  MACRO
                    mov cs:[NumRegisters], ax
                    mov cs:[NumRegisters+2], bx
                    mov cs:[NumRegisters+4], cx
                    mov cs:[NumRegisters+6], dx
                    mov cs:[NumRegisters+8], si
                    mov cs:[NumRegisters+10], di
                    mov cs:[NumRegisters+12], bp
                    mov cs:[NumRegisters+16], ds
                    mov cs:[NumRegisters+18], es
                    mov cs:[NumRegisters+20], ss
                    mov bx, sp
                    mov ax, ss:[bx+8]
                    mov cs:[NumRegisters+24], ax            ; получили ip
                    mov ax, ss:[bx+10]
                    mov cs:[NumRegisters+22], ax            ; получили cs
                    add bx, 14
                    mov cs:[NumRegisters+14], bx            ; получили sp
                    ENDM

Start:
            ; mov ax, offset FindOutRegisters
            ; mov ax, offset FillOutDrawAndSaveBuffer
            ; mov ax, offset DrawFrameInVideoMemory
            ; mov ax, offset DeleteFrameAndFreeBuffers
            ; mov ax, offset CompareAndUpdatesBuffers
            ; mov ax, offset EndOfInt                       - для проверки

            ; Садимся на 9-ое прерывание (09h - клавиатура IRQ1)

            call SetColorsOfFrame
            mov ax, 3509h           ; 35-ая функция 21-ого прерывания берёт из таблицы
                                    ; прерываний адрес старого обработчика, номер которого
                                    ; мы положили в AL, и кладёт сегментную часть адреса в es,
                                    ; а смещение в bx
            int 21h
            mov SegOld09, es        ; SegOld09 = es
            mov OfsOld09, bx        ; OfsOld09 = bx

            mov dx, offset MyOwn09  ; dx = смещение MyOwn09
            mov ax, 2509h           ; 25-aя функция 21-ого прерывания устанавливает в таблицу
                                    ; прерываний на месте функции, которую мы указываем в AL,
                                    ; смещение, указанное в dx
            int 21h

            ; Садимся на 8-ое прерывание (08h - таймерное прерывание IRQ0)
;             mov ax, 3508h           ;
;             int 21h
;
;             mov SegOld08, es        ;
;             mov OfsOld08, bx        ;
;
;             mov dx, offset MyOwn08  ;
;             mov ax, 2508h           ;
;                                     ;
;                                     ;
;             int 21h                 ; здесь аналогично коду выше

            ; Теперь нужно сделать программу резидентной

            mov ax, 3100h           ; для этого есть 31-ая функция 21-ого прерывания
            mov dx, offset EndOfInt ; dx = смещение метки EndOfInt, соответствующее концу
                                    ; программы

            shr dx, 4               ; 31-ая функция сохраняет память 16-байтными параграфами.
                                    ; Поэтому мы указываем ей смещение EndOfInt, делённое на 16
            inc dx                  ; Деление должно быть с округлением в большую сторону,
                                    ; чтобы наша программа не была "обрезана"
            int 21h

; Обработчик 9-ого прерывания
MyOwn09     proc
            push ax bx es dx        ; сохраняем регистры, которые будут нами использованы
            SaveOtherRegisters

            in al, 60h              ; al = сканкод нажатой клавиши
            cmp al, POP_KEY         ; Сравниваем нажатую клавишу с горячей
            je  @@NewInterrupt      ; Если наша клавиша, то переходим в наш обработчик
            jmp @@OldInterrupt      ; Если не наша клавиша, то переходим в дефолтный обработчик

            @@NewInterrupt:
                push ds             ; так все переменные и массивы, объявленные здесь, лежат
                mov ax, cs          ; в code segment, а адресация по умолчанию идёт от ds,
                mov ds, ax          ; мы временно делаем ds = cs (ниже мы вернём как было)

                cmp [IsFrameOn], 0       ; (нужны ли скобки?)
                je @@DrawFrame
                jne @@DeleteFrame

                @@DrawFrame:
                    call MoveRegisterToTextRegister
                    call FillOutDrawAndSaveBuffer
                    call DrawFrameInVideoMemory
                    not [IsFrameOn]
                    jmp @@finishInt

                @@DeleteFrame:
                    not [IsFrameOn]
                    call DeleteFrameAndFreeBuffers
                    jmp @@finishInt

            @@finishInt:

            pop ds

            in al, 61h              ;
            or al, 80h              ;
            out 61h, al             ;
            and al, not 80h         ;
            out 61h, al             ; Стандартная операция "мигания битом", сигнализирующая о том,
                                    ; что прерывание приняло сканкод, и можно готовить следующий

            mov al, 20h             ;
            out 20h, al             ; Сигнал о том, что обработка IRQ1 завершен
            pop dx es bx ax         ; возвращаем регистры обратно
            iret

            @@OldInterrupt:
            pop dx es bx ax         ; возвращаем регистры обратно
            db 0eah
OfsOld09    dw 0
SegOld09    dw 0

IsFrameOn   db 0        ; если IsFrameOn = 0, то рамки в данный момент на экране нет
                        ; иначе (IsFrameOn = 1) - она есть
            endp

; Обработчик 8-ого прерывания
; MyOwn08     proc
;             push ax es ds       ; сохраняем регистры, которые будут нами использованы
;             cmp cs:[IsFrameOn], 0        ; проверяем, показывается ли на экране рамка
;
;             je @@OldInterrupt       ; если нет - то идём в старый обработчик
;             jne @@NewInterrupt      ; если есть - нужна обработка буферов
;
;             @@NewInterrupt:
;                 mov ax, cs
;                 mov ds, ax
;                 call CompareAndUpdatesBuffers
;
;             @@OldInterrupt:
;             pop ds es ax         ; возвращаем регистры обратно
;             db 0eah
; OfsOld08    dw 0
; SegOld08    dw 0
;             endp

; MyOwn08 proc
;
;         pushf                  ; сохранить флаги
;         push ax
;         push es
;         push ds
;
;         cmp cs:[IsFrameOn], 0
;         je  GoOld
;
;         mov ax, cs
;         mov ds, ax             ; переключаем DS на свой сегмент
;
;         call CompareAndUpdatesBuffers
;
; GoOld:
;         pop ds
;         pop es
;         pop ax
;         db 0EAh
; OfsOld08 dw 0
; SegOld08 dw 0
;
;         endp

even
SaveBuffer      dw 200 dup(0)

even
DrawBuffer      dw 200 dup(0)

even
TextRegisters   db ' 30 30 30 ax = 0000# bx = 0000# cx = 0000# dx = 0000# si = 0000# di = 0000# bp = 0000# sp = 0000# ds = 0000# es = 0000# ss = 0000# cs = 0000# ip = 0000#$'

NumRegisters    dw 13 dup(0)

end         Start

; написать README на Github к проге (добавить туда описание проги,
; скриншоты для полноты картины)





