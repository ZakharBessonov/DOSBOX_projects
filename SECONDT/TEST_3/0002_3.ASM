.model tiny
.code
.286

org 100h
locals @@

Start:
    cld
    var dw 20 dup(0)            ; 40 bytes

    lea bx, [var]
    mov ax, 3h
    call GetNumbers             ; entering color attributes

    call SaveCmdLineString      ;
    mov [var+4], dx             ; var[4] = strlen(string)
    mov [var+6], bx             ; var[6] = &string, add terminator

    call SaveStartOfVideoMem    ; es = 0b800h

    mov ax, [var+4]             ;
    call CountAddOfStartCell    ;
    mov [var+8], bx             ; var[8] = address of start cell in video memory for string

    push [var+8]                ;
    push [var+4]                ;
    call PrintBackground        ; print background in video memory
                                ; т. к. PASCAL, то стек очищает вызываемая

    mov di, [var+8]             ;
    mov cx, [var+4]             ;
    call PrintFrame             ; print frame

    push [var+4]                ;
    push [var+6]                ;
    push [var+8]                ;
    call PrintString            ; print string from command line
    add sp, 6                   ; т. к. CDECL, то стек очищает вызывающая

	mov ax, 4c00h
	int 21h			; end

;-------------------------------------------------------------------------------------
; SaveCmdLineString - register function
; Expects: None
; Returns: DX - length of string from command line
;          BX - address of the beginning of string from command line in memory DS:[BX]
; Info:    Put length of string from command line to DX and address of the beginning of
;          string from command line in memory to BX. Besides, add '#' in the end of string
;          from command line
; Damage:  No damage
;-------------------------------------------------------------------------------------
SaveCmdLineString:
    mov bx, 0080h
	mov dl, [bx]		;
    sub dl, 9           ; dl = strlen(string)
    xor dh, dh          ; dx = strlen(string)
	add bx, 10          ; bx = &string

	add bx, dx

	mov byte ptr [bx], '#'		; add terminator
    sub bx, dx

    ret


;-------------------------------------------------------------------------------------
; SaveStartOfVideoMem - register function
; Expects: None
; Returns: ES - address of the beginning of video memory (0b800h)
; Info:    Put address of the beginning of video memory to ES
; Damage:  DI = 0b800h
;-------------------------------------------------------------------------------------
SaveStartOfVideoMem:
    mov di, 0b800h
	mov es, di				; es = 0b800h

    ret


;-------------------------------------------------------------------------------------
; CountAddOfStartCell - register function
; Expects: AX - length of string from command line
; Returns: BX - address of start cell in video memory for printing string ES:[BX]
; Info:    Put address of start cell in video memory (relative to ES) for printing
;          string to BX
; Damage:  No damage
;-------------------------------------------------------------------------------------
CountAddOfStartCell:
    START_SHIFT equ 13*80*2+80
    ; mov byte ptr es:[START_SHIFT], 03h
	; mov byte ptr es:[START_SHIFT+1], 4eh
    xor bx, bx
    mov bx, START_SHIFT
    sub bx, ax
    shr bx, 1
    shl bx, 1

    ret


;-------------------------------------------------------------------------------------
; PrintBackground - stack function (PASCAL)
; Expects: 1st arg - address of start cell in video memory for printing string ES:[BX]
;          2nd arg - length of string
; Returns: None
; Info:    Print background in video memory relative to address from 1st arg
; Damage:  DI, BX, AX, CX, DH
;-------------------------------------------------------------------------------------
PrintBackground:
    push bp                ;
    mov bp, sp             ; пролог функции

    mov di, [bp+6]         ; di = [bp+6] = 1st arg
    sub di, 6              ; на три знакоместа назад от start cell
    sub di, 160            ; на строку вверх

    xor bx, bx

    mov dh, byte ptr [var]
    mov al, 20h
    mov ah, dh             ; цветовой атрибут и символ фона
    mov cx, [bp+4]         ; cx = [bp+4] = 2nd arg
    add cx, 6h

    @@do_while:
        rep stosw
        mov cx, [bp+4]
        add cx, 6h
        sub di, cx         ; переход на следующую строчку
        sub di, cx         ;
        add di, 160        ;
        inc bx
        cmp bx, 03h
        jne @@do_while

    mov sp, bp             ; эпилог функции
    pop bp                 ;
    ret 4                  ; очистка стека вызываемой функцией


;-------------------------------------------------------------------------------------
; PrintFrame - register function
; Expects: ES - address of the beginning of video memory (0b800h)
;          DI - address of start cell in video memory for printing string ES:[DI]
;          CX - length of string from command line
; Returns: None
; Info:    Print frame for string
; Damage:  DX, AX, BX, SI
;-------------------------------------------------------------------------------------
PrintFrame:
    mov si, cx
    sub di, 4       ; на два знакоместа назад от es:[di]
    sub di, 160     ; на строку вверх

    xor dx, dx
    mov byte ptr es:[di], 0c9h
    mov bh, byte ptr [var+1]
	mov byte ptr es:[di+1], bh

    add di, 2h

    mov al, 0cdh          ; цветовой атрибут и символ рамки dx
    mov ah, bh
    add cx, 2h

    rep stosw           ; верхняя рамка

    mov byte ptr es:[di], 0bbh
	mov byte ptr es:[di+1], bh
    add di, 160

    @@do_while1:                ; боковая правая рамка
        mov byte ptr es:[di], 0bah
        mov byte ptr es:[di+1], bh
        add di, 160
        inc dx
        cmp dx, 01h
        jne @@do_while1

    xor dx, dx
    mov byte ptr es:[di], 0bch
	mov byte ptr es:[di+1], bh

    sub di, 2h

    std
    mov cx, si
    add cx, 2h
    rep stosw           ; нижняя рамка

    mov byte ptr es:[di], 0c8h
	mov byte ptr es:[di+1], bh

    sub di, 160

    mov byte ptr es:[di], 0bah
	mov byte ptr es:[di+1], bh

    cld

    ret


;-------------------------------------------------------------------------------------
; PrintString - stack function (CDECL)
; Expects: 1st arg - address of start cell in video memory for printing string
;          2nd arg - address of the beginning of string from command line in memory
;          3rd arg - length of string from command line
; Returns: None
; Info:    Print string in video memory starting to address from 1st arg
; Damage:  DI, SI, BX, CX, AX, DH
;-------------------------------------------------------------------------------------
PrintString:
    push bp
    mov bp, sp              ; пролог функции

    mov di, [bp + 4]        ; di = [bp + 4] = 1st arg
    mov si, [bp + 6]        ; si = [bp + 6] = 2st arg
    mov bx, [bp + 8]        ; bx = [bp + 8] = 3rd arg

    inc si                  ; to skip space

    mov cx, 1h
    mov dh, byte ptr [var+2]
    mov ah, dh

    @@do_while:
        lodsb       ; al = [ds:si]
        stosw       ; memory[es:di] = ax
        inc cx
        cmp cx, bx
        jne @@do_while

    mov sp, bp      ; эпилог функции
    pop bp
    ret



;-------------------------------------------------------------------------------------
; GetNumbers - register function
; Expects: BX - the memory address where the numbers will be placed
;          AX - the count of numbers
; Returns: CH - error code (0h if no error, 1h if there is some error)
;          DS:[BX] = number 1
;          DS:[BX+1] = number 2
;          DS:[BX+2] = number 3 and so on
; Info:    Reads the number of hexadecimal numbers specified in AX from the command
;          line and places them at the address specified in BX (the first number is
;          placed at DS:[BX], the second at DS:[BX+1], and so on).
; Damage:  DX, SI
;-------------------------------------------------------------------------------------
GetNumbers:
    cmp ax, 0h
    je @@_exit_no_error

    xor cx, cx
    xor dx, dx

    @@do_while:
        call GetNumber
        cmp ch, 0h
        jne @@exit_with_error
        inc dx
        cmp dx, ax
        jne @@do_while


    @@_exit_no_error:
    mov ch, 0h
    ret

    @@exit_with_error:
    mov ch, 1h
    ret



;-------------------------------------------------------------------------------------
; GetNumber - register function
; Expects: BX - the memory address where the numbers will be placed
;          DX - the number of the number currently being read
; Returns: CH - error code (0h if no error, 1h if there is some error)
; Info:    Reads the hexadecimal number from the command line (with help of value in DX)
;          and places them at the address specified in DS:[BX+DX].
; Damage:  SI
;-------------------------------------------------------------------------------------
GetNumber:
    ; mov si, 0081h + dx * 3 + 1

    mov si, dx
    shl si, 1
    add si, dx
    add si, 0081h
    inc si

    cmp byte ptr [si], '0'          ; process first char
    jb @@exit_with_error
    cmp byte ptr [si], '9'
    jbe @@process_first_digit

    cmp byte ptr [si], 'A'
    jb @@exit_with_error
    cmp byte ptr [si], 'F'
    jbe @@process_first_letter
    jae @@exit_with_error

    @@process_first_digit:
    mov cl, byte ptr [si]
    sub cl, '0'

    jmp @@common_part

    @@process_first_letter:
    mov cl, byte ptr [si]
    sub cl, 'A'
    add cl, 10

    @@common_part:

    shl cl, 4
    add bx, dx
    mov byte ptr [bx], cl
    sub bx, dx

    cmp byte ptr [si+1], '0'        ; process second char
    jb @@exit_with_error
    cmp byte ptr [si+1], '9'
    jbe @@process_second_digit

    cmp byte ptr [si+1], 'A'
    jb @@exit_with_error
    cmp byte ptr [si+1], 'F'
    jbe @@process_second_letter
    jae @@exit_with_error

    @@process_second_digit:
    add cl, byte ptr [si+1]
    sub cl, '0'

    jmp @@common_part2

    @@process_second_letter:
    add cl, byte ptr [si+1]
    sub cl, 'A'
    add cl, 10

    @@common_part2:

    add bx, dx
    mov byte ptr [bx], cl
    sub bx, dx

    @@exit_no_error:
    mov ch, 0h
    ret

    @@exit_with_error:
    mov ch, 1h
    ret

end	Start
