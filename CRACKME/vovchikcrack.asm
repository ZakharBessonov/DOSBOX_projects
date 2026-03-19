.286
.model tiny
.code
org 100h

locals @@

Start:
            ;  Садимся на 21-ое прерывание (21h - прерывание DOS)
            mov ax, 3521h           ; 35-ая функция 21-ого прерывания берёт из таблицы
                                    ; прерываний адрес старого обработчика, номер которого
                                    ; мы положили в AL, и кладёт сегментную часть адреса в es,
                                    ; а смещение в bx
            int 21h

            mov SegOld21, es        ;
            mov OfsOld21, bx        ;

            mov dx, offset MyOwn21  ; dx = смещение MyOwn08
            mov ax, 2521h           ; 25-aя функция 21-ого прерывания устанавливает в таблицу
                                    ; прерываний на месте функции, которую мы указываем в AL,
                                    ; смещение, указанное в dx
            int 21h

            ; Теперь нужно сделать программу резидентной

            mov ax, 3100h           ; для этого есть 31-ая функция 21-ого прерывания
            mov dx, offset EndOfInt ; dx = смещение метки EndOfInt, соответствующее концу
                                    ; программы

            shr dx, 4               ; 31-ая функция сохраняет память 16-байтными параграфами.
                                    ; Поэтому мы указываем ей смещение EndOfInt, делённое на 16
            inc dx                  ; Деление должно быть с округлением в большую сторону,
                                    ; чтобы наша программа не была "обрезана"
            int 21h

MyOwn21     proc
            push bx       ; сохраняем регистры, которые будут нами использованы

            cmp ah, 09h
            je @@ChangeMessage
            jne @@Continue

            @@ChangeMessage:

                mov bx, dx
                cmp byte ptr [bx], 'F'
                jne @@Continue

                push cs
                pop ds

                mov ah, 02h
                mov dl, 07h
                int 21h

                mov ah, 09h
                mov dx, offset MyString

            @@Continue:
            pop bx         ; возвращаем регистры обратно
            db 0eah
OfsOld21    dw 0
SegOld21    dw 0
            endp

MyString    db 'Хоп хэй лала лэй - ты взломан!$'

EndOfInt:

end     Start
