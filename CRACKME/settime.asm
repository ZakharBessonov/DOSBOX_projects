.286
.model tiny
locals @@

.code
org 100h

Start:
                mov ah, 2dh

                mov ch, 18
                mov cl, 48
                mov dh, 0
                mov dl, 0

                int 21h

                mov ah, 04ch
                int 21h

end             Start
