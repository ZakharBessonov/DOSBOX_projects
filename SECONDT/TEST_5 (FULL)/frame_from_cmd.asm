.model tiny
.data

var dw 10 dup(0)
strs dw 10 dup(0)
lens dw 10 dup(0)

.code
.286

org 100h

; EXTRN DrawFrameWithText:NEAR
EXTRN DrawFrameWithTextInGivenPosition:NEAR
PUBLIC var
PUBLIC strs
PUBLIC lens

Start:
                    ; START_SHIFT          equ 13*80*2+80
                    START_SHIFT          equ 50

                    mov ax, 0081h
                    mov bx, START_SHIFT
                    push 0b800h
                    pop es
                    ; call DrawFrameWithText
                    mov dx, 160
                    call DrawFrameWithTextInGivenPosition

	                mov ax, 4c00h
	                int 21h			; end

end                 Start
