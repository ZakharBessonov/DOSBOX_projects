.model tiny
.code
.286
org 100h

Start: 			mov ah, 00h			;
			mov al, 3h			;
			int 10h				;
			mov di, 0b800h			;
			mov es, di			;
			mov ax, 100h			;
			mov bx, 1h			;
			mul bx				;
			mov bx, ax			;
			add bx, 0h			;
			mov byte ptr es:[bx], 03h       ;
			mov byte ptr es:[bx+1], 4eh or 80h	;

			mov ax, 4c00h			;
			int 21h				;

end			Start 
	
 