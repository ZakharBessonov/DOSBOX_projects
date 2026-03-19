.286
.model tiny
.code
org 100h

Start:
                    mov ax, 5046h
                    lea bx, [String]
                    call ItoA
                    mov ax, 4c00h
                    int 21h

String db '0000'

ItoA                proc
                    mov dx, ax
                    mov cx, bx
                    add bx, 4

                    @@loop_1:
                        and ax, 0fff0h      ; зануляем последние 4 байта
                        sub dx, ax
                        cmp dx, 10
                        jb @@digit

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

end                 Start
