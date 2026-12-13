; ParkPulse - pipe-safe console I/O.
; Irvine32's ReadInt/ReadString/WriteString use ReadConsole/WriteConsole, which fail silently when the
; program's stdin/stdout are pipes (as when app.py launches parking.exe). These replacements use
; ReadFile/WriteFile, so they work with pipes AND with a normal console window.
; Register conventions match Irvine32:
;   PP_ReadInt     -> EAX = value
;   PP_ReadString  EDX = buffer, ECX = max chars -> EAX = chars read (buffer is null-terminated)
;   PP_WriteString EDX = offset of null-terminated string
;   PP_WriteDec    EAX = unsigned value
;   PP_Crlf
.386
.model flat, stdcall
INCLUDELIB kernel32.lib
EXTERN GetStdHandle@4:PROC
EXTERN ReadFile@20:PROC
EXTERN WriteFile@20:PROC

.data
ppWritten DWORD 0
ppRdLen   DWORD 0
ppRdPos   DWORD 0
ppRdBuf   BYTE 256 DUP(0)
ppCrlfStr BYTE 13,10,0

.code
PP_WriteString PROC USES eax ebx ecx edx
    mov ebx,edx
    xor ecx,ecx
wsLen:
    cmp BYTE PTR [ebx+ecx],0
    je wsLenDone
    inc ecx
    jmp wsLen
wsLenDone:
    test ecx,ecx
    jz wsExit
    push ecx
    push -11                    ; STD_OUTPUT_HANDLE
    call GetStdHandle@4
    pop ecx
    push 0
    push OFFSET ppWritten
    push ecx
    push ebx
    push eax
    call WriteFile@20
wsExit:
    ret
PP_WriteString ENDP

PP_Crlf PROC USES edx
    mov edx,OFFSET ppCrlfStr
    call PP_WriteString
    ret
PP_Crlf ENDP

PP_WriteDec PROC USES eax ebx ecx edx esi
    LOCAL numBuf[16]:BYTE
    lea esi,numBuf
    add esi,15
    mov BYTE PTR [esi],0
    mov ebx,10
wdLoop:
    xor edx,edx
    div ebx
    add dl,'0'
    dec esi
    mov [esi],dl
    test eax,eax
    jnz wdLoop
    mov edx,esi
    call PP_WriteString
    ret
PP_WriteDec ENDP

; returns next input byte in EAX, or -1 at end of input
PP_GetByte PROC USES ecx edx
    mov eax,ppRdPos
    cmp eax,ppRdLen
    jb gbHave
    push -10                    ; STD_INPUT_HANDLE
    call GetStdHandle@4
    mov ppRdLen,0
    mov ppRdPos,0
    push 0
    push OFFSET ppRdLen
    push 256
    push OFFSET ppRdBuf
    push eax
    call ReadFile@20
    test eax,eax
    jz gbEof
    cmp ppRdLen,0
    je gbEof
gbHave:
    mov ecx,ppRdPos
    movzx eax,BYTE PTR ppRdBuf[ecx]
    inc ppRdPos
    ret
gbEof:
    mov ppRdLen,0
    mov ppRdPos,0
    mov eax,-1
    ret
PP_GetByte ENDP

PP_ReadString PROC USES ebx ecx edx esi edi
    mov edi,edx
    mov esi,ecx
    xor ebx,ebx
rsLoop:
    call PP_GetByte
    cmp eax,-1
    je rsDone
    cmp al,10
    je rsDone
    cmp al,13
    je rsLoop
    cmp ebx,esi
    jae rsLoop
    mov [edi+ebx],al
    inc ebx
    jmp rsLoop
rsDone:
    mov BYTE PTR [edi+ebx],0
    mov eax,ebx
    ret
PP_ReadString ENDP

PP_ReadInt PROC USES ebx ecx edx esi
    LOCAL lineBuf[32]:BYTE
    lea edx,lineBuf
    mov ecx,31
    call PP_ReadString
    lea esi,lineBuf
riSkip:
    cmp BYTE PTR [esi],' '
    jne riSign
    inc esi
    jmp riSkip
riSign:
    xor ebx,ebx
    cmp BYTE PTR [esi],'-'
    jne riPlus
    mov ebx,1
    inc esi
    jmp riDigits
riPlus:
    cmp BYTE PTR [esi],'+'
    jne riDigits
    inc esi
riDigits:
    xor eax,eax
riLoop:
    movzx ecx,BYTE PTR [esi]
    sub ecx,'0'
    cmp ecx,9
    ja riDone
    imul eax,eax,10
    add eax,ecx
    inc esi
    jmp riLoop
riDone:
    test ebx,ebx
    jz riOut
    neg eax
riOut:
    test eax,eax                ; clears OF/CF
    ret
PP_ReadInt ENDP
END
