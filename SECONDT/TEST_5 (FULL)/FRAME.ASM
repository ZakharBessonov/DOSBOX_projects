.model tiny
.code
.286

locals @@

EXTRN GetNumbers:NEAR
EXTRN GetNumber: NEAR
EXTRN var:       WORD
EXTRN strs:      WORD
EXTRN lens:      WORD
PUBLIC DrawFrameWithText

;-------------------------------------------------------------------------------------
; DrawFrameWithText - register function
; Expects:  AX - address of the beginning of string in memory DS:[AX]
;           BX - START_SHIFT in memory relative to es:[0000]
;           ES - segment address where we draw frame (for example, 0b800h - video memory)
;           !! Function also requires three arrays for store data - var dw 20 dup(0), strs dw 20 dup(0)
;           and lens dw 20 dup(0)
; Returns:  None
; Info:     Draw frame with text from DS:[AX] in memory, and middle of frame is es:[START_SHIFT].
; Damage:   DX
;-------------------------------------------------------------------------------------
DrawFrameWithText   proc
                    MAX_LENGTH_OF_STRING equ 100

                    push bx si di bp         ; save non-volatile
                    push bx ax
                    cld

                    lea bx, [var]
                    pop di
                    mov ax, 3h
                    call GetNumbers             ; entering color attributes to var[0], var[1] and var[2]

                    mov [var+6], di             ;
                    add [var+6], 9h             ; var[6] = &string

                    mov bx, [var+6]             ;
                    call CountAndSaveStrings    ; save addresses of strings in strs and their lengths in lens
                    mov [var+10], bx            ; var[10] = count of strings

                    mov bx, [var+10]            ;
                    call FindMaxLength          ; finds string with maximum length and put this length to ax
                    mov [var+12], ax            ; var[12] = maximum length of string

                    mov ax, [var+12]            ;
                    pop dx                      ; dx = START_SHIFT
                    call CountAddOfStartCell    ;
                    mov [var+8], bx             ; var[8] = address of start cell in video memory for string
                    push dx                     ;

                    mov ah, byte ptr [var]      ;
                    mov al, byte ptr [var+1]    ;
                    mov di, [var+8]             ;
                    mov cx, [var+12]            ;
                    mov dx, [var+10]            ;
                    call PrintBackAndFrame      ; print frame in video memory

                    pop dx                      ;

                    push dx                     ;
                    push [var+10]               ;
                    push [var+2]                ;
                    call PrintText              ; print text to video memory
                    add sp, 6                   ; т. к. CDECL, то стек очищает вызывающая

                    pop bp di si bx
                    ret
                    endp


;-------------------------------------------------------------------------------------
; CountAndSaveStrings - register function
; Expects: BX - address of the beginning of string from command line in memory DS:[BX]
; Returns: BX - count of strings
; Info:    Save addresses of strings in [strs] and their lengths in [lens], count of strings
;          saved in BX
; Damage:  DI, ES, DX, AL, CX
;-------------------------------------------------------------------------------------
CountAndSaveStrings proc
                    mov di, ds
                    push es
                    mov es, di              ; es = ds

                    mov di, bx              ; now bx is free in essence
                    xor bx, bx              ; bx - counter of strings
                    mov dx, di              ; dx save old di

                    mov al, '#'
                    mov cx, MAX_LENGTH_OF_STRING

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
                        pop es
                        ret

                    endp


;-------------------------------------------------------------------------------------
; FindMaxLength - register function
; Expects: BX - count of strings in strs
; Returns: AX - maximum length of string
; Info:    Finds string with maximum length in [lens] and put this length to AX
; Damage:  DX
;-------------------------------------------------------------------------------------
FindMaxLength       proc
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
                    endp


;-------------------------------------------------------------------------------------
; CountAddOfStartCell - register function
; Expects: AX - maximum length of string from command line
;          DX - START_SHIFT
; Returns: BX - address of start cell in video memory for printing string ES:[BX]
; Info:    Put address of start cell in video memory (relative to ES) for printing
;          string to BX
; Damage:  No damage
;-------------------------------------------------------------------------------------
CountAddOfStartCell proc
                    ; mov byte ptr es:[START_SHIFT], 03h
	                ; mov byte ptr es:[START_SHIFT+1], 4eh
                    xor bx, bx
                    mov bx, dx
                    sub bx, ax
                    shr bx, 1       ;
                    shl bx, 1       ; округление до четного в меньшую сторону

                    ret
                    endp

;-------------------------------------------------------------------------------------
; PrintBackAndFrame - register function
; Expects:  AH - color atribute for background
;           AL - color atribute for frame
;           DI - address of START_SHIFT in video memory for printing string ES:[DI]
;           CX - maximum length of string from command line
;           DX - count of strings
;           ES - address at which video memory begin
; Returns:  None
; Info:     Print backgroud and frame for strings
; Damage:   No damage
;-------------------------------------------------------------------------------------
PrintBackAndFrame   proc
                    push si di bp         ; save non-volatile

                    sub di, 4                 ; на два знакоместа назад от es:[di]

                    push dx
                    shr dx, 1
                    inc dx
                    @@do_while1:
                        sub di, 160            ; на строку вверх
                        dec dx
                        cmp dx, 0h
                        jne @@do_while1
                    ; now in DI save cell in memory, where we start print background from
                    pop dx

                    push ax bx cx dx    ;
                    mov dx, cx          ;
                    add dx, 3h          ;
                    mov cl, 0bbh        ;
                    mov ch, al          ;
                    mov bl, 0cdh        ;
                    mov bh, al          ;
                    mov ah, al          ;
                    mov al, 0c9h        ;
                    call PrintString    ;
                    pop dx cx bx ax     ; draw top line

                    mov si, dx

                    push ax bx cx dx
                    mov dx, cx
                    add dx, 3h
                    mov cl, 0bah
                    mov ch, al
                    mov bl, 20h
                    mov bh, ah
                    mov ah, al
                    mov al, 0bah

                    @@loop_1:                  ; draw middle lines
                        call PrintString
                        dec si
                        jnz @@loop_1

                    pop dx cx bx ax

                    push ax bx cx dx    ;
                    mov dx, cx          ;
                    add dx, 3h          ;
                    mov cl, 0bch        ;
                    mov ch, al          ;
                    mov bl, 0cdh        ;
                    mov bh, al          ;
                    mov ah, al          ;
                    mov al, 0c8h        ;
                    call PrintString    ; draw bottom line
                    pop dx cx bx ax     ;

                    pop bp di si
                    ret
                    endp


;-------------------------------------------------------------------------------------
; PrintString - register function
; Expects:  AX - color atribute and symbol for leftmost character
;           BX - color atribute and symbol for middle characters
;           CX - color atribute and symbol for rightmost characters
;           DX - length of string
;           DI - start cell in video memory
; Returns:  None
; Info:     Print one string to video memory
; Damage:   No damage
;-------------------------------------------------------------------------------------
PrintString         proc
                    push ax bx cx dx
                    push dx
                    xchg dx, cx
                    sub cx, 2

                    stosw
                    mov ax, bx
                    rep stosw
                    mov ax, dx
                    stosw

                    pop dx
                    shl dx, 1
                    sub di, dx          ; "возврат каретки"
                    add di, 160         ; переход на следубющую строку

                    pop dx cx bx ax
                    ret
                    endp


;-------------------------------------------------------------------------------------
; PrintText - stack function (CDECL)
; Expects: 1st arg - color attribute for symbols in string
;          2nd arg - count of string
;          3rd rag - START_SHIFT
; Returns: None
; Info:    Print text in video memory
; Damage: AX, CX, BX, DX, DI, SI
;-------------------------------------------------------------------------------------
PrintText           proc
                    push bp
                    mov bp, sp              ; пролог функции

                    mov cx, [bp + 4]        ; cx = [bp + 4] = 1st arg
                    mov dx, [bp + 6]        ; dx = [bp + 6] = 2nd arg
                    mov di, [bp + 8]        ; di = [bp + 8] = 3rd rag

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
                            lodsb       ; al = ds:[si]
                            cmp al, '#'
                            je @@exit_do_while3
                            stosw       ; memory es:[di] = ax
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
                    endp

end
