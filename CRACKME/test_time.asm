.286
.model tiny
locals @@

.code
org 100h

Start:
                mov ah, 02ch                        ;
                int 21h                             ;
                mov dl, cl
                mov ah, 02h

                int 21h

                mov ah, 04ch
                int 21h

end             Start





