.286
.model tiny
locals @@

.data
TruePassword    db '{y|lfwhzz~vyk+'         ; шифр Цезаря со смещением на 7 позиций вперёд
PromptToInput   db 'ВВЕДИТЕ ПАРОЛЬ (символ доллара является служебным,', 0dh, 0ah
                db 'не входит в пароль, все символы после него (включая его самого)', 0dh, 0ah
                db 'игнорируются): $'
CRLF            db 0dh, 0ah, '$'                    ; \r\n
AccessGranted   db 0dh, 0ah, 'Access granted! Now you can do your dark hacker dealings.$'
AccessDenied    db 0dh, 0ah, 'Access denied! Think better.$'
BufferOverflow  db 0dh, 0ah, '!! BUFFER OVERFLOW. GET OUT OF HERE, DIRTY HACKER !!$'
Canary          db 0

.code
org 100h
MAX_LENGTH_OF_PASSWORD      equ     20h
;-------------------------------------------------------------------------------------
; AddTerminator - macros
; Expects:  DX - offset of string DS:[DX] where fn 0ah has written the string
; Returns:  None
; Info:     Add terminator '$' in the end of the string in DS:[DX]
; Damage:   No damage
;-------------------------------------------------------------------------------------
AddTerminator           MACRO
                        push bx di
                        mov di, dx
                        xor bx, bx
                        mov bl, byte ptr ds:[di+1]
                        add bx, 2
                        mov byte ptr ds:[di+bx], '$'
                        pop bx di
                        ENDM


Start:
                        mov ah, 02ch                        ;
                        int 21h                             ;
                        mov [Canary], cl                    ; получаем значение для канарейки

                        mov ah, 09h                         ;
                        mov dx, offset PromptToInput        ;
                        int 21h                             ; вывод предложения на ввод пароля

                        call InputParol

                        cmp ax, 0
                        je @@right_password

                        @@wrong_password:                   ; если пароль неверный
                        mov ah, 09h
                        mov dx, offset AccessDenied
                        jmp @@finish

                        @@right_password:                   ; если пароль правильный
                        mov ah, 09h
                        mov dx, offset AccessGranted

                        @@finish:
                        int 21h

                        mov ah, 04ch
                        int 21h


;-------------------------------------------------------------------------------------
; InputParol - stack function
; Expects:  None
; Returns:  AX - result of comparison of passwords (-1 (FFFF) if 1st str less than 2nd (in
;                lexicographical order 1st str comes before the 2nd), 0 if 1st and 2nd
;                strs match, and 1 else)
; Info:     Compare strings from ES:[SI] and ES:[DI] and return result in AX
; Damage:   AX, DX
;-------------------------------------------------------------------------------------
InputParol              proc
                        ; push bp bx            ; save non-volatile
                        mov bp, sp

                        sub sp, 20          ; выделяем буфер из 20 байтов на стеке
                        mov byte ptr [bp-20], MAX_LENGTH_OF_PASSWORD
                        mov ah, [Canary]
                        mov [bp-1], ah

                        mov ah, 0ah         ;
                        lea dx, [bp-20]     ;
                        int 21h             ; ввод пароля пользователем

                        AddTerminator

                        mov ah, [bp-1]
                        cmp ah, [Canary]
                        jne @@BUFFER_OVERFLOW_ERROR

                        lea si, [bp-18]                 ;
                        mov di, offset TruePassword     ;
                        call StrCmp                     ; сравнить пароли

                        mov sp, bp
                        ; pop bx bp
                        ret

                        @@BUFFER_OVERFLOW_ERROR:
                            mov ah, 09h
                            mov dx, offset BufferOverflow
                            int 21h

                            mov ah, 04ch
                            int 21h

                        endp


;-------------------------------------------------------------------------------------
; StrCmp - register function
; Expects:  SI - offset of 1st string DS:[SI]
;           DI - offset of 2nd string ES:[DI]
;           (both strings must be terminated with '$')
; Returns:  AX - result of comparison (-1 (FFFF) if 1st str less than 2nd (in
;                lexicographical order 1st str comes before the 2nd), 0 if 1st and 2nd
;                strs match, and 1 else)
; Info:     Compare strings from ES:[SI] and ES:[DI] and return result in AX
; Damage:   DX
;-------------------------------------------------------------------------------------
StrCmp                  proc
                        push bx              ; save non-volatile
                        xor bx, bx

                        @@loop_comparison:
                            mov dl, byte ptr ds:[si]
                            mov dh, byte ptr es:[di]
                            sub dh, 7               ; учитываем шифр Цезаря

                            mov bl, dl
                            sub bl, '$'
                            mov bh, dh
                            sub bh, '$'

                            cmp bx, 0
                            je @@return_0000
                            cmp bl, 0
                            je @@return_FFFF
                            cmp bh, 0
                            je @@return_0001

                            cmp dl, dh
                            je @@continue_comparison
                            jmp @@count_result

                            @@continue_comparison:
                                inc si
                                inc di
                                jmp @@loop_comparison



                        @@count_result:
                        cmp dl, dh
                        jb @@return_FFFF
                        ja @@return_0001

                        @@return_0001:
                        mov ax, 01h
                        jmp @@exit

                        @@return_0000:
                        xor ax, ax
                        jmp @@exit

                        @@return_FFFF:
                        mov ax, 0ffffh
                        jmp @@exit

                        @@exit:

                        pop bx
                        ret
                        endp

end                     Start
