.286
.model tiny
.code
org 100h

Start:

Again:
    mov ax, 1111h
    mov bx, 2222h
    mov cx, 3333h
    mov dx, 4444h
    mov si, 5555h
    mov di, 6666h
    mov bp, 7777h
    mov sp, 8888h

;     push ax
;     push bx
;     push cx
;     push dx
;     push si
;     push di
;     push bp
;
;     pop bp
;     pop di
;     pop si
;     pop dx
;     pop cx
;     pop bx
;     pop ax

    cli
    in al, 60h
    cmp al, 1
    mov ax, 1111h
    sti
    jne Again

    mov ax, 4c00h
    int 21h

end Start


