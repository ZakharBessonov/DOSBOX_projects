.model tiny
.code
.286
org 100h

Start: 	mov ah, 00h				; third text regime
	mov al, 3h				;
	int 10h					;

	mov di, 0b800h				;
	mov es, di				; es = 0b800h
	xor bx, bx				; bx = 0

StartOfCycle:
	cmp bx, 320				; while (bx < 180)
	je EndOfCycle				;
	
		mov byte ptr es:[bx], 03h       	;
		mov byte ptr es:[bx+1], 4eh		;
		add bx, 2h				;
		jmp StartOfCycle			;
EndOfCycle:
	mov ax, 4c00h				;
	int 21h					;

end	Start 
	
 