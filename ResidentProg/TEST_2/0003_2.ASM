.286
.model tiny
.code
org 100h

Start:
    int 09h

    push 0
    pop es

    mov bx, 4*09h

    cli
    mov es:[bx], offset New09

    mov ax, cs
    mov es:[bx+2], ax
    sti

    int 09h

    pushf
    push cs
    call New09

    mov ax, 3100h
    mov dx, offset EOPPP
    shr dx, 4
    inc dx
    int 21h

New09   proc
        push ax bx es
        push 0b800h
        pop es
        mov bx, (80d*5+40d)*2
        mov ah, 4eh

        in al, 60h                  ; al = scancode
        mov es:[bx], ax             ; displayed scancode

        in al, 61h                  ; al = 61h      0000 ->
        or al, 80h
        out 61h, al
        and al, not 80h
        out 61h, al

        mov al, 20h
        out 20h, al

        pop es bx ax
        iret
        endp

EOPPP:
end     Start
