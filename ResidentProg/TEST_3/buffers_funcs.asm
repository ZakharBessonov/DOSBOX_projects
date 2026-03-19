.model tiny
.code
.286

locals @@

EXTRN DrawFrameWithTextInGivenPosition:NEAR
EXTRN ItoA:NEAR
EXTRN SaveBuffer:WORD
EXTRN DrawBuffer:WORD
EXTRN TextRegisters: BYTE
EXTRN NumRegisters:WORD

PUBLIC MoveRegisterToTextRegister
PUBLIC FillOutDrawAndSaveBuffer
PUBLIC DrawFrameInVideoMemory
PUBLIC DeleteFrameAndFreeBuffers
PUBLIC CompareAndUpdatesBuffers
PUBLIC SetColorsOfFrame
PUBLIC var
PUBLIC strs
PUBLIC lens

var dw 15 dup(0)
strs dw 20 dup(0)
lens dw 20 dup(0)

FRAME_SHIFT     equ 6*80*2+68           ; смещение ячейки видеопамяти, в котором находится
                                        ; верхний левый угол рамки
FRAME_LENGTH    equ 13                  ; длина рамки в знакоместах
FRAME_WIDTH     equ 15                  ; ширина рамки в знакоместах
FRAME_AREA      equ 13*15               ; площадь рамки в знакоместах

;-------------------------------------------------------------------------------------
; CopyFromEsDiToDsSi - macros for convenience
;-------------------------------------------------------------------------------------
CopyFromEsDiToDsSi      MACRO
                        push ax
                        mov ax, es:[di]
                        mov ds:[si], ax
                        pop ax
                        ENDM

;-------------------------------------------------------------------------------------
; SetColorsOfFrame - register function
; Expects: string TextRegisters db '...'
; Returns: None
; Info:    Set colors in string TextRegisters
; Damage:  ES, CX
;-------------------------------------------------------------------------------------
SetColorsOfFrame    proc
                    push bx si di         ; save non-volatile
                    mov si, 0081h
                    mov di, offset TextRegisters
                    mov bx, ds
                    mov es, bx
                    mov cx, 9
                    rep movsb

                    pop di si bx
                    ret
                    endp


;-------------------------------------------------------------------------------------
; MoveRegisterToTextRegister - register function
; Expects: There are values of all registers in NumRegisters
; Returns: None
; Info:    Fills TextRegisters with values of all registers from NumRegisters
; Damage:  AX, CX
;-------------------------------------------------------------------------------------
MoveRegisterToTextRegister    proc
                    push bx si di         ; save non-volatile
                    xor si, si
                    mov di, 15               ; смещение относительно начала TextRegisters
                    mov cx, 13

                    @@loop_1:
                        mov ax, [NumRegisters+si]
                        lea bx, [TextRegisters+di]
                        push cx
                        call ItoA
                        pop cx
                        add si, 2
                        add di, 11
                        dec cx
                        jnz @@loop_1

                    pop di si bx
                    ret
                    endp


;-------------------------------------------------------------------------------------
; FillOutDrawAndSaveBuffer - register function
; Expects: Three buffers - SaveBuffer, DrawBuffer (195 * 2 bytes each) and Registers (special
;          strin-samole for drawing frame)
; Returns: None
; Info:    Fills SaveBuffer with what was in the video memory before, draw frame in DrawBuffer
; Damage:  AX, ES, DX, CX
;-------------------------------------------------------------------------------------
FillOutDrawAndSaveBuffer    proc
                    push bx si di bp         ; save non-volatile
                    mov ax, ds
                    mov es, ax

                    push ds
                    mov ax, 0b800h
                    mov ds, ax

                    mov di, offset SaveBuffer
                    mov si, FRAME_SHIFT
                    mov ax, FRAME_WIDTH

                    @@loop_1:
                        mov cx, FRAME_LENGTH
                        rep movsw                   ; [ds:si] -> [es:di]
                        sub si, 2 * FRAME_LENGTH
                        add si, 160
                        dec ax
                        jnz @@loop_1

                    pop ds

                    mov ax, offset TextRegisters
                    mov bx, offset DrawBuffer
                    mov dx, FRAME_LENGTH * 2
                    call DrawFrameWithTextInGivenPosition

                    pop bp di si bx
                    ret
                    endp

;-------------------------------------------------------------------------------------
; DrawFrameInVideoMemory - register function
; Expects: There is already drawn frame in DrawBuffer
; Returns: None
; Info:    Copy frame from DrawBuffer to video memory
; Damage:  ES, CX
;-------------------------------------------------------------------------------------
DrawFrameInVideoMemory    proc
                    push bx si di bp         ; save non-volatile
                    mov bx, 0b800h
                    mov es, bx

                    mov si, offset DrawBuffer
                    mov di, FRAME_SHIFT
                    mov bx, FRAME_WIDTH

                    @@loop_1:
                        mov cx, FRAME_LENGTH
                        rep movsw                   ; [ds:si] -> [es:di]
                        sub di, 2 * FRAME_LENGTH
                        add di, 160
                        dec bx
                        jnz @@loop_1

                    pop bp di si bx
                    ret
                    endp


;-------------------------------------------------------------------------------------
; DeleteFrameAndFreeBuffers - register function
; Expects: None
; Returns: None
; Info:    Copy SaveBuffer to video memory, then reset SaveBuffer and DrawBuffer
; Damage:  AX, CX
;-------------------------------------------------------------------------------------
DeleteFrameAndFreeBuffers    proc
                    push bx si di bp         ; save non-volatile
                    mov bx, 0b800h
                    mov es, bx

                    mov si, offset SaveBuffer
                    mov di, FRAME_SHIFT
                    mov bx, FRAME_WIDTH

                    @@loop_1:
                        mov cx, FRAME_LENGTH
                        rep movsw                   ; [ds:si] -> [es:di]
                        sub di, 2 * FRAME_LENGTH
                        add di, 160
                        dec bx
                        jnz @@loop_1

                    mov ax, ds
                    mov es, ax

                    xor ax, ax
                    mov di, offset DrawBuffer       ;
                    mov cx, FRAME_AREA              ;
                    rep stosw                       ; обнуляем DrawBuffer

                    mov di, offset SaveBuffer       ;
                    mov cx, FRAME_AREA              ;
                    rep stosw                       ; обнуляем SaveBuffer

                    pop bp di si bx
                    ret
                    endp


;-------------------------------------------------------------------------------------
; CompareAndUpdatesBuffers - register function
; Expects: None
; Returns: None
; Info:    Compare DrawBuffer and video memory, save changes in SaveBuffer and DrawBuffer
; Damage:  AX, ES
;-------------------------------------------------------------------------------------
CompareAndUpdatesBuffers    proc
                    push bx si di bp         ; save non-volatile

                    mov ax, 0b800h
                    mov es, ax

                    mov di, FRAME_SHIFT
                    mov si, offset DrawBuffer
                    mov ax, FRAME_WIDTH
                    mov bx, FRAME_LENGTH
                    @@loop_1:
                        cmpsw
                        je @@skip

                        CopyFromEsDiToDsSi
                        sub si, offset DrawBuffer
                        add si, offset SaveBuffer
                        CopyFromEsDiToDsSi
                        sub si, offset SaveBuffer
                        add si, offset DrawBuffer

                        @@skip:
                        dec bx
                        jnz @@same_string
                        jz @@next_string

                        @@same_string:
                        add si, 2
                        add di, 2
                        jmp @@loop_1
                        @@next_string:
                        add si, 2
                        sub di, FRAME_LENGTH * 2
                        add di, 160
                        mov bx, FRAME_LENGTH
                        dec ax
                        jnz @@loop_1

                    pop bp di si bx
                    ret
                    endp

end
