.model tiny

.data

var dw 20 dup(0)
strs dw 20 dup(0)
lens dw 20 dup(0)

.code
.286

org 100h
locals @@

Start:
    START_SHIFT          equ 13*80*2+80
    MAX_LENGTH_OF_STRING equ 100

    cld

    lea bx, [var]
    mov ax, 3h
    call GetNumbers             ; entering color attributes

    call SaveCmdLineString      ;
    mov [var+4], dx             ; var[4] = strlen(string)
    mov [var+6], bx             ; var[6] = &string

    mov bx, [var+6]             ;
    call CountAndSaveStrings    ; save addresses of strings in strs and their lengths in lens
    mov [var+10], bx            ; var[10] = count of strings

    mov bx, [var+10]            ;
    call FindMaxLength          ; finds string with maximum length and put this length to ax
    mov [var+12], ax            ; var[12] = maximum length of string

    call SaveStartOfVideoMem    ; es = 0b800h

    mov ax, [var+12]            ;
    call CountAddOfStartCell    ;
    mov [var+8], bx             ; var[8] = address of start cell in video memory for string

    push [var+8]                ;
    push [var+12]               ;
    push [var+10]               ;
    call PrintBackground        ; print background in video memory
                                ; т. к. PASCAL, то стек очищает вызываемая

    mov di, [var+8]             ;
    mov cx, [var+12]            ;
    mov bp, [var+10]            ;
    call PrintFrame             ; print frame

    push [var+10]               ;
    push [var+2]                ;
    call PrintString            ; print string from command line
    add sp, 4                   ; т. к. CDECL, то стек очищает вызывающая
;
;     push [lens]
;     push [lens+2]
;     push [lens+4]
;     push [var+12]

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

	mov byte ptr [bx], '$'		; add terminator
    sub bx, dx

    ret


;-------------------------------------------------------------------------------------
; CountAndSaveStrings - register function
; Expects: BX - address of the beginning of string from command line in memory DS:[BX]
; Returns: BX - count of strings
; Info:    Save addresses of strings in [strs] and their lengths in [lens], count of strings
;          saved in BX
; Damage:  DI, ES, DX, AL, CX
;-------------------------------------------------------------------------------------
CountAndSaveStrings:
    mov di, ds
    mov es, di              ; es = ds

    mov di, bx              ; now bx is free in essence
    xor bx, bx              ; bx - counter of strings
    mov dx, di              ; dx save old di

    mov al, '#'
    mov cx, MAX_LENGTH_OF_STRING             ;

    @@do_while:
        repne scasb
        dec di

        shl bx, 1
        mov [lens+bx], di
        sub [lens+bx], dx

        mov [strs+bx], dx
        shr bx, 1
        ; now di points to '#'. We need to inc di
        inc di
        mov dx, di
        mov cx, MAX_LENGTH_OF_STRING
        inc bx
        cmp byte ptr [di], '$'
        je @@finish
        jmp @@do_while

    @@finish:
        ret


;-------------------------------------------------------------------------------------
; FindMaxLength - register function
; Expects: BX - count of strings in strs
; Returns: AX - maximum length of string
; Info:    Finds string with maximum length in [lens] and put this length to AX
; Damage:  DX
;-------------------------------------------------------------------------------------
FindMaxLength:
    xor ax, ax          ; save maximum length
    xor dx, dx

    cmp bx, 0h
    je @@exit

    @@do_while:
        dec bx
        shl bx, 1
        cmp [lens+bx], ax
        jbe @@no_change_ax

        mov ax, [lens+bx]

        @@no_change_ax:
        shr bx, 1

        cmp bx, 0h
        je @@exit
        jmp @@do_while

    @@exit:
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
; Expects: AX - maximum length of string from command line
; Returns: BX - address of start cell in video memory for printing string ES:[BX]
; Info:    Put address of start cell in video memory (relative to ES) for printing
;          string to BX
; Damage:  No damage
;-------------------------------------------------------------------------------------
CountAddOfStartCell:
    ; mov byte ptr es:[START_SHIFT], 03h
	; mov byte ptr es:[START_SHIFT+1], 4eh
    xor bx, bx
    mov bx, START_SHIFT
    sub bx, ax
    shr bx, 1       ;
    shl bx, 1       ; округление до четного в меньшую сторону

    ret


;-------------------------------------------------------------------------------------
; PrintBackground - stack function (PASCAL)
; Expects: 1st arg - address of start cell in video memory for printing string ES:[BX]
;          2nd arg - maximum length of string
;          3rd arg - count of string
;          var[0] = color attribute for background
; Returns: None
; Info:    Print background in video memory relative to address from 1st arg
; Damage:  DI, AX, CX, DH, SI
;-------------------------------------------------------------------------------------
PrintBackground:
    push bp                ;
    mov bp, sp             ; пролог функции

    mov di, [bp+8]         ; di = [bp+8] = 1st arg
    mov cx, [bp+6]         ; cx = [bp+6] = 2nd arg
    mov si, [bp+4]         ; si = [bp+4] = 3rd arg
    cmp si, 0h
    je @@exit
    sub di, 6              ; на три знакоместа назад от start cell

    mov bx, si                ; save old si
    shr si, 1
    inc si
    @@do_while1:
        sub di, 160            ; на строку вверх
        dec si
        cmp si, 0h
        jne @@do_while1
    ; now in DI save cell in memory, where we start print background from
    mov si, bx                 ; restore value of SI
    add si, 2h                 ; the background contains two more lines than the number of lines

    mov dh, byte ptr [var]
    mov al, 20h
    mov ah, dh             ; цветовой атрибут и символ фона
    add cx, 6h

    @@do_while2:
        rep stosw
        mov cx, [bp+6]
        add cx, 6h
        sub di, cx         ; переход на следующую строчку
        sub di, cx         ;
        add di, 160        ;
        dec si
        cmp si, 0h
        jne @@do_while2

    @@exit:
    mov sp, bp             ; эпилог функции
    pop bp                 ;
    ret 6                  ; очистка стека вызываемой функцией


;-------------------------------------------------------------------------------------
; PrintFrame - register function
; Expects: ES - address of the beginning of video memory (0b800h)
;          DI - address of start cell in video memory for printing string ES:[DI]
;          CX - maximum length of string from command line
;          BP - count of strings
;          var[1] = color attribute for frame
; Returns: None
; Info:    Print frame for string
; Damage:  DX, AX, BX, SI
;-------------------------------------------------------------------------------------
PrintFrame:
    mov si, cx
    sub di, 4       ; на два знакоместа назад от es:[di]

    mov bx, bp                ; save old bp
    shr bp, 1
    inc bp
    @@do_while1:
        sub di, 160            ; на строку вверх
        dec bp
        cmp bp, 0h
        jne @@do_while1
    ; now in DI save cell in memory, where we start print background from
    mov bp, bx                 ; restore value of bp

    ; sub di, 160     ; на строку вверх - заменено кодом выше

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

    @@do_while2:                ; боковая правая рамка
        mov byte ptr es:[di], 0bah
        mov byte ptr es:[di+1], bh
        add di, 160
        inc dx
        cmp dx, bp
        jne @@do_while2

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

    @@do_while3:                ; боковая правая рамка
        mov byte ptr es:[di], 0bah
        mov byte ptr es:[di+1], bh
        sub di, 160
        inc dx
        cmp dx, bp
        jne @@do_while3
    cld

    ret


;-------------------------------------------------------------------------------------
; PrintString - stack function (CDECL)
; Expects: 1st arg - color attribute for symbols in string
;          2th arg - count of string
; Returns: None
; Info:    Print string in video memory
; Damage: AX, CX, BX, DX, DI, SI
;-------------------------------------------------------------------------------------
PrintString:
    push bp
    mov bp, sp              ; пролог функции

    mov cx, [bp + 4]        ; cx = [bp + 4] = 1st arg
    mov dx, [bp + 6]        ; dx = [bp + 6] = 2st arg

    mov di, START_SHIFT
    shr dx, 1
    @@do_while1:
        sub di, 160            ; на строку вверх
        dec dx
        cmp dx, 0h
        jne @@do_while1
    ; now in DI save cell in memory, where we start print string
    mov dx, [bp + 6]                 ; restore value of dx bx

    xor bx, bx
    mov ah, cl

    @@do_while2:
        shl bx, 1
        mov si, [strs+bx]
        inc si          ; skip space
        push di
        sub di, [lens+bx]
        shr di, 1
        shr bx, 1
        shl di, 1

        @@do_while3:
            lodsb       ; al = [ds:si]
            cmp al, '#'
            je @@exit_do_while3
            stosw       ; memory[es:di] = ax
            jmp @@do_while3

        @@exit_do_while3:

        pop di
        add di, 160
        inc bx
        cmp bx, dx
        jne @@do_while2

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
