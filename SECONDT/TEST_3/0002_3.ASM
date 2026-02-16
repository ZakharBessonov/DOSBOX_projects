.model tiny
.code
.286

org 100h
locals @@

Start:
    cld
    var dw 20 dup(0)    ; 40 bytes

    call SaveCmdLineString      ; var[0] = strlen(string), var[2] = &string, add terminator
    call SaveStartOfVideoMem    ; es = 0b800h
    call CountAddOfStartCell    ; var[4] = address of start cell in video memory for string

    push [var + 4]
    push [var]
    call PrintBackground        ; print background in video memory
                                ; т. к. PASCAL, то стек очищает вызываемая

    call PrintFrame             ; print frame

    push [var + 2]
    push [var + 4]
    call PrintString            ; print string from command line
    add sp, 4                   ; т. к. CDECL, то стек очищает вызывающая

	mov ax, 4c00h
	int 21h			; end

SaveCmdLineString:
    mov si, 80h
	mov dl, [si]		; dl = strlen(string)si = &string
	inc si              ; si = &string

	xor dh, dh
	mov di, dx
	add di, si

	mov byte ptr [di], '$'		; add terminator
    mov [var], dx
    mov [var+2], si
    xor di, di
    xor si, si

    ret

SaveStartOfVideoMem:
    mov di, 0b800h
	mov es, di				; es = 0b800h
    xor di, di
    ret

CountAddOfStartCell:
    START_SHIFT equ 13*80*2+80
    ; mov byte ptr es:[START_SHIFT], 03h
	; mov byte ptr es:[START_SHIFT+1], 4eh
    mov bx, START_SHIFT
    sub bx, [var]
    shr bx, 1
    shl bx, 1
    mov [var+4], bx
    xor bx, bx

    ret

PrintBackground:        ; функция PASCAL
    push bp
    mov bp, sp      ; пролог функции

    mov di, [bp+6]
    sub di, 6       ; на три знакоместа назад от [var+4]
    sub di, 160     ; на строку вверх

    xor bx, bx

    mov ax, 2020h          ; цветовой атрибут и символ фона
    mov cx, [bp+4]
    add cx, 6h

    @@do_while:
        rep stosw
        mov cx, [bp+4]
        add cx, 6h
        sub di, cx
        sub di, cx
        add di, 160
        inc bx
        cmp bx, 03h
        jne @@do_while

    xor ax, ax
    xor cx, cx
    xor di, di

    mov sp, bp      ; эпилог функции
    pop bp
    ret 4

PrintFrame:
    mov di, [var+4]
    sub di, 4       ; на два знакоместа назад от [var+4]
    sub di, 160     ; на строку вверх

    xor bx, bx
    mov byte ptr es:[di], 0c9h
	mov byte ptr es:[di+1], 20h

    add di, 2h

    mov ax, 20cdh       ; цветовой атрибут и символ рамки
    mov cx, [var]
    add cx, 2h

    rep stosw           ; верхняя рамка

    mov byte ptr es:[di], 0bbh
	mov byte ptr es:[di+1], 20h
    add di, 160

    @@do_while1:                ; боковая правая рамка
        mov word ptr es:[di], 20bah
        add di, 160
        inc bx
        cmp bx, 01h
        jne @@do_while1

    xor bx, bx
    mov byte ptr es:[di], 0bch
	mov byte ptr es:[di+1], 20h

    sub di, 2h

    std
    mov cx, [var]
    add cx, 2h
    rep stosw           ; нижняя рамка

    mov byte ptr es:[di], 0c8h
	mov byte ptr es:[di+1], 20h

    sub di, 160

    mov byte ptr es:[di], 0bah
	mov byte ptr es:[di+1], 20h

    cld

    ret

PrintString:            ; функция CDECL
    push bp
    mov bp, sp      ; пролог функции

    mov di, [bp + 4]
    mov si, [bp + 6]

    inc si

    mov bx, 1h

    @@do_while:
        lodsb       ; al = [ds:si]
        mov ah, 2bh
        stosw       ; memory[es:di] = ax
        inc bx
        cmp bx, [var]
        jne @@do_while

    mov sp, bp      ; эпилог функции
    pop bp
    ret

end	Start

; var[0] = strlen(string)
; var[2] = &string
; var[4] = address of start cell in video memory for string
