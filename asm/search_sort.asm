; Search, statistics and occupied-slot ordering.
.386
.model flat, stdcall
include Irvine32.inc
SEARCH_SORT_MODULE EQU 1
include data.inc
.data
searchKind DWORD ?
searchNum DWORD ?
searchPlate BYTE 16 DUP(0)
sortKind DWORD ?
occupiedCount DWORD 0
occupiedIdx DWORD 100 DUP(0)
occTmp DWORD 0
freeTmp DWORD 0
overTmp DWORD 0
pipeSS BYTE "|",0
okSS BYTE "OK|",0
notFoundSS BYTE "ERR|NOT_FOUND",0
invalidSS BYTE "ERR|INVALID",0
.code
SearchVehicle PROC USES eax ebx ecx edx esi edi
    call PP_ReadInt
    mov searchKind,eax
    cmp eax,1
    je searchByPlate
    cmp eax,2
    je searchByTicket
    cmp eax,3
    je searchBySlot
    jmp searchInvalid
searchByPlate:
    mov edx,OFFSET searchPlate
    mov ecx,15
    call PP_ReadString
    mov esi,OFFSET parkingSlots
    mov ecx,100
sPlateLoop:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne sPlateNext
    lea edi,[esi+ParkingSlot.Plate]
    mov ebx,esi
    mov esi,edi
    mov edi,OFFSET searchPlate
    push ecx
    mov ecx,16
    cld
    repe cmpsb
    pop ecx
    mov esi,ebx
    je searchFound
sPlateNext:
    add esi,TYPE ParkingSlot
    loop sPlateLoop
    jmp searchNotFound
searchByTicket:
    call PP_ReadInt
    mov searchNum,eax
    mov esi,OFFSET parkingSlots
    mov ecx,100
sTicketLoop:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne sTicketNext
    mov eax,(ParkingSlot PTR [esi]).TicketID
    cmp eax,searchNum
    je searchFound
sTicketNext:
    add esi,TYPE ParkingSlot
    loop sTicketLoop
    jmp searchNotFound
searchBySlot:
    call PP_ReadInt
    mov searchNum,eax
    cmp eax,1
    jl searchInvalid
    cmp eax,100
    jg searchInvalid
    dec eax
    imul eax,TYPE ParkingSlot
    mov esi,OFFSET parkingSlots
    add esi,eax
    cmp (ParkingSlot PTR [esi]).Status,1
    je searchFound
    jmp searchNotFound
searchFound:
    mov edx,OFFSET okSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).SlotID
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    lea edx,[esi+ParkingSlot.Plate]
    call PP_WriteString
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).TicketID
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).Category
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).VehicleType
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).HoursParked
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).FineAmount
    call PP_WriteDec
    call PP_Crlf
    ret
searchNotFound:
    mov edx,OFFSET notFoundSS
    call PP_WriteString
    ret
searchInvalid:
    mov edx,OFFSET invalidSS
    call PP_WriteString
    ret
SearchVehicle ENDP

PrintLiveStats PROC USES eax ebx ecx edx esi
    xor ebx,ebx
    xor edx,edx
    mov esi,OFFSET parkingSlots
    mov ecx,100
statsLoop:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne statsNext
    inc ebx
    cmp (ParkingSlot PTR [esi]).HoursParked,3
    jl statsNext
    inc edx
statsNext:
    add esi,TYPE ParkingSlot
    loop statsLoop
    mov occTmp,ebx
    mov overTmp,edx
    mov eax,100
    sub eax,ebx
    mov freeTmp,eax
    mov edx,OFFSET okSS
    call PP_WriteString
    mov eax,occTmp
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,freeTmp
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,TotalRevenue
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,overTmp
    call PP_WriteDec
    call PP_Crlf
    ret
PrintLiveStats ENDP

SortOccupied PROC USES eax ebx ecx edx esi edi
    call PP_ReadInt
    mov sortKind,eax
    cmp eax,1
    jl sortInvalid
    cmp eax,3
    jg sortInvalid
    mov occupiedCount,0
    mov esi,OFFSET parkingSlots
    xor ebx,ebx
    mov ecx,100
collectLoop:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne collectNext
    mov eax,occupiedCount
    mov occupiedIdx[eax*4],ebx
    inc occupiedCount
collectNext:
    add esi,TYPE ParkingSlot
    inc ebx
    loop collectLoop

    ; Bubble sort indices by selected field. The list contains slot array indices.
    mov ecx,occupiedCount
    cmp ecx,1
    jbe printSorted
    dec ecx
outerSort:
    push ecx
    xor ebx,ebx
innerSort:
    mov eax,occupiedIdx[ebx*4]
    mov esi,OFFSET parkingSlots
    imul eax,TYPE ParkingSlot
    add esi,eax
    mov edi,esi
    mov eax,occupiedIdx[ebx*4+4]
    mov esi,OFFSET parkingSlots
    imul eax,TYPE ParkingSlot
    add esi,eax
    mov eax,sortKind
    cmp eax,1
    je cmpSlot
    cmp eax,2
    je cmpTicket
    mov eax,(ParkingSlot PTR [edi]).Category
    mov edx,(ParkingSlot PTR [esi]).Category
    cmp eax,edx
    jmp maybeSwap
cmpSlot:
    mov eax,(ParkingSlot PTR [edi]).SlotID
    cmp eax,(ParkingSlot PTR [esi]).SlotID
    jmp maybeSwap
cmpTicket:
    mov eax,(ParkingSlot PTR [edi]).TicketID
    cmp eax,(ParkingSlot PTR [esi]).TicketID
maybeSwap:
    jbe noSwap
    mov eax,occupiedIdx[ebx*4]
    xchg eax,occupiedIdx[ebx*4+4]
    mov occupiedIdx[ebx*4],eax
noSwap:
    inc ebx
    mov eax,occupiedCount
    dec eax
    cmp ebx,eax
    jl innerSort
    pop ecx
    loop outerSort
printSorted:
    mov ecx,occupiedCount
    xor ebx,ebx
printSortLoop:
    cmp ebx,occupiedCount
    jge sortDone
    mov eax,occupiedIdx[ebx*4]
    imul eax,TYPE ParkingSlot
    mov esi,OFFSET parkingSlots
    add esi,eax
    mov eax,(ParkingSlot PTR [esi]).SlotID
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).Category
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).Status
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    lea edx,[esi+ParkingSlot.Plate]
    call PP_WriteString
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).TicketID
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).VehicleType
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).HoursParked
    call PP_WriteDec
    mov edx,OFFSET pipeSS
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).FineAmount
    call PP_WriteDec
    call PP_Crlf
    inc ebx
    jmp printSortLoop
sortDone:
    ret
sortInvalid:
    mov edx,OFFSET invalidSS
    call PP_WriteString
    ret
SortOccupied ENDP
END
