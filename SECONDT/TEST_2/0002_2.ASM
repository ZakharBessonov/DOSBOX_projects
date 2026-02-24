.model tiny
.code
.286

org 100h

Start:	mov si, 80h			; cl = strlen(string)
		mov cl, [si]		; si = &string
		inc si

		xor ch, ch
		mov di, cx
		add di, si

		mov byte ptr [di], '$'		; add terminator

		mov ah, 09h		; print string from command line
		mov dx, si
		int 21h

		mov ax, 4c00h
		int 21h			; end

end	Start



