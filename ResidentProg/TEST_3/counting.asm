.286
.model tiny
.code
locals @@

PUBLIC GetNumbers
PUBLIC GetNumber
PUBLIC ItoA

;-------------------------------------------------------------------------------------
; GetNumbers - register function
; Expects: BX - the memory address where the numbers will be placed
;          AX - the count of numbers
;          DI - address of string in memory
; Returns: CH - error code (0h if no error, 1h if there is some error)
;          DS:[BX] = number 1
;          DS:[BX+1] = number 2
;          DS:[BX+2] = number 3 and so on
; Info:    Reads the number of hexadecimal numbers specified in AX from the command
;          line and places them at the address specified in BX (the first number is
;          placed at DS:[BX], the second at DS:[BX+1], and so on).
; Damage:  DX, SI
;-------------------------------------------------------------------------------------
GetNumbers          proc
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
                    endp


;-------------------------------------------------------------------------------------
; GetNumber - register function
; Expects: BX - the memory address where the numbers will be placed
;          DX - the number of the number currently being read
;          DI - address of string in memory
; Returns: CH - error code (0h if no error, 1h if there is some error)
; Info:    Reads the hexadecimal number from the command line (with help of value in DX)
;          and places them at the address specified in DS:[BX+DX].
; Damage:  SI
;-------------------------------------------------------------------------------------
GetNumber           proc
                    ; mov si, di + dx * 3 + 1

                    mov si, dx
                    shl si, 1
                    add si, dx
                    add si, di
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
                    endp

;-------------------------------------------------------------------------------------
; MoveRegisterToTextRegister - register function
; Expects: AX - number (2 bytes)
;          BX - address (offset relative to CS) where to print string (4 chars)
; Returns: None
; Info:    Convert number from AX to string and write it to address CS:[BX]
; Damage:  DX, CX
;-------------------------------------------------------------------------------------
ItoA                proc
                    mov dx, ax
                    mov cx, bx
                    add bx, 4

                    @@loop_1:
                        and ax, 0fff0h      ; зануляем последние 4 байта
                        sub dx, ax
                        cmp dx, 10
                        jb @@digit

                        sub dx, 10
                        add dx, 'A'
                        jmp @finish_convert


                        @@digit:
                        add dx, '0'
                        jmp @finish_convert

                        @finish_convert:
                        mov byte ptr cs:[bx-1], dl
                        shr ax, 4
                        mov dx, ax
                        dec bx
                        cmp bx, cx
                        jne @@loop_1

                    ret
                    endp

end
