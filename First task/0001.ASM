.model tiny
.code

org 100h		; PC = 256 ;
Start: 			mov ah, 02h		; AH = 9 ;
			mov dx, offset Hello	; DX = &Hello ;
			int 21h			;
			mov ax, 4c00h		; DOS Fn 4ch - exit(AL) ;			
			int 21h			; (*IntrTable[0x21])();

Bye			db 'Mew$'
Hello			db 0dh, 0ah, 'MEOW MEOW PLTRSHK$'
end			Start

			