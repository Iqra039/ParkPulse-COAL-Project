; Parking operations: allocation, billing, time advance and fine handling.
.386
.model flat, stdcall
include Irvine32.inc
PARKING_CORE_MODULE EQU 1
include data.inc
.data
plateInput BYTE 16 DUP(0)
ticketInput DWORD ?
catInput DWORD ?
typeInput DWORD ?
timeText BYTE "00:00",0
slotIndex DWORD ?
rate DWORD ?
hoursTmp DWORD ?
baseFee DWORD ?
totalTmp DWORD ?
pipe BYTE "|",0
okText BYTE "OK|",0
errFull BYTE "ERR|FULL",0
errNotFound BYTE "ERR|NOT_FOUND",0
errAlready BYTE "ERR|ALREADY_PARKED",0
errInvalid BYTE "ERR|INVALID",0
.code
ParkVehicle PROC USES eax ebx ecx edx esi edi
    mov edx,OFFSET plateInput
    mov ecx,15
    call PP_ReadString
    cmp eax,0
    je badInput
    mov eax,0
    call PP_ReadInt
    mov catInput,eax
    call PP_ReadInt
    mov typeInput,eax
    cmp eax,1
    jl badInput
    cmp eax,4
    jg badInput
    mov eax,catInput
    cmp eax,1
    jl badInput
    cmp eax,4
    jg badInput
    mov esi,OFFSET parkingSlots
    mov ecx,100
dupLoop:
    cmp (ParkingSlot PTR [esi]).Status,0
    je nextDup
    mov ebx,esi
    lea esi,[ebx+ParkingSlot.Plate]
    mov edi,OFFSET plateInput
    push ecx
    mov ecx,16
    cld
    repe cmpsb
    pop ecx
    mov esi,ebx
    je alreadyParked
nextDup:
    add esi,TYPE ParkingSlot
    loop dupLoop

    mov esi,OFFSET parkingSlots
    mov ecx,100
findSlot:
    cmp (ParkingSlot PTR [esi]).Status,0
    jne nextSlot
    mov eax,(ParkingSlot PTR [esi]).Category
    cmp eax,catInput
    je foundSlot
nextSlot:
    add esi,TYPE ParkingSlot
    loop findSlot
    mov edx,OFFSET errFull
    call PP_WriteString
    ret
foundSlot:
    mov (ParkingSlot PTR [esi]).Status,1
    mov eax,catInput
    mov (ParkingSlot PTR [esi]).Category,eax
    mov eax,typeInput
    mov (ParkingSlot PTR [esi]).VehicleType,eax
    mov eax,NextTicketID
    mov (ParkingSlot PTR [esi]).TicketID,eax
    inc NextTicketID
    mov (ParkingSlot PTR [esi]).HoursParked,0
    mov (ParkingSlot PTR [esi]).FineAmount,0
    mov ebx,esi
    lea edi,[ebx+ParkingSlot.Plate]
    mov esi,OFFSET plateInput
    mov ecx,16
    cld
    rep movsb
    mov esi,ebx
    mov edx,OFFSET okText
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).SlotID
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).TicketID
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov edx,OFFSET timeText
    call PP_WriteString
    call PP_Crlf
    ret
alreadyParked:
    mov edx,OFFSET errAlready
    call PP_WriteString
    ret
badInput:
    mov edx,OFFSET errInvalid
    call PP_WriteString
    ret
ParkVehicle ENDP

ExitVehicle PROC USES eax ebx ecx edx esi edi
    call PP_ReadInt
    mov ticketInput,eax
    mov esi,OFFSET parkingSlots
    mov ecx,100
findTicket:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne nextTicket
    mov eax,(ParkingSlot PTR [esi]).TicketID
    cmp eax,ticketInput
    je ticketFound
nextTicket:
    add esi,TYPE ParkingSlot
    loop findTicket
    mov edx,OFFSET errNotFound
    call PP_WriteString
    ret
ticketFound:
    mov eax,(ParkingSlot PTR [esi]).HoursParked
    cmp eax,1
    jae hoursReady
    mov eax,1
hoursReady:
    mov hoursTmp,eax
    mov ebx,0
    mov eax,(ParkingSlot PTR [esi]).VehicleType
    cmp eax,1
    jne rate2
    mov ebx,50
    jmp calcFee
rate2:
    cmp eax,2
    jne rate3
    mov ebx,100
    jmp calcFee
rate3:
    cmp eax,3
    jne rate4
    mov ebx,120
    jmp calcFee
rate4:
    cmp eax,4
    jne invalidExit
    mov ebx,150
calcFee:
    mov eax,hoursTmp
    mul ebx
    mov baseFee,eax
    add eax,(ParkingSlot PTR [esi]).FineAmount
    mov totalTmp,eax
    add TotalRevenue,eax
    mov edx,OFFSET okText
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).SlotID
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    lea edx,[esi+ParkingSlot.Plate]
    call PP_WriteString
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,hoursTmp
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,baseFee
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).FineAmount
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,totalTmp
    call PP_WriteDec
    call PP_Crlf
    ; Clear mutable fields but retain SlotID and Category.
    mov (ParkingSlot PTR [esi]).Status,0
    mov (ParkingSlot PTR [esi]).TicketID,0
    mov (ParkingSlot PTR [esi]).VehicleType,0
    mov (ParkingSlot PTR [esi]).HoursParked,0
    mov (ParkingSlot PTR [esi]).FineAmount,0
    lea edi,[esi+ParkingSlot.Plate]
    mov ecx,16
    xor eax,eax
    cld
    rep stosb
    ret
invalidExit:
    mov edx,OFFSET errInvalid
    call PP_WriteString
    ret
ExitVehicle ENDP

AdvanceTime PROC USES eax ecx edx esi
    mov esi,OFFSET parkingSlots
    mov ecx,100
advLoop:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne advNext
    inc (ParkingSlot PTR [esi]).HoursParked
advNext:
    add esi,TYPE ParkingSlot
    loop advLoop
    mov edx,OFFSET okText
    call PP_WriteString
    mov eax,1
    call PP_WriteDec
    call PP_Crlf
    ret
AdvanceTime ENDP

AddFine PROC USES eax ecx edx esi
    call PP_ReadInt
    mov slotIndex,eax
    call PP_ReadInt
    cmp eax,0
    jle fineInvalid
    mov rate,eax
    mov esi,OFFSET parkingSlots
    mov ecx,100
fineFind:
    mov eax,(ParkingSlot PTR [esi]).SlotID
cmp eax,slotIndex
je fineSlot
    add esi,TYPE ParkingSlot
    loop fineFind
    mov edx,OFFSET errNotFound
    call PP_WriteString
    ret
fineSlot:
    cmp (ParkingSlot PTR [esi]).Status,1
    jne fineMissing
    mov eax,rate
    add (ParkingSlot PTR [esi]).FineAmount,eax
    mov edx,OFFSET okText
    call PP_WriteString
    mov eax,slotIndex
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).FineAmount
    call PP_WriteDec
    call PP_Crlf
    ret
fineMissing:
    mov edx,OFFSET errNotFound
    call PP_WriteString
    ret
fineInvalid:
    mov edx,OFFSET errInvalid
    call PP_WriteString
    ret
AddFine ENDP

PrintFullMap PROC USES eax ecx edx esi
    mov esi,OFFSET parkingSlots
    mov ecx,100
mapLoop:
    mov eax,(ParkingSlot PTR [esi]).SlotID
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).Category
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).Status
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    lea edx,[esi+ParkingSlot.Plate]
    call PP_WriteString
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).TicketID
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).VehicleType
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).HoursParked
    call PP_WriteDec
    mov edx,OFFSET pipe
    call PP_WriteString
    mov eax,(ParkingSlot PTR [esi]).FineAmount
    call PP_WriteDec
    call PP_Crlf
    add esi,TYPE ParkingSlot
    dec ecx
    jnz mapLoop
    ret
PrintFullMap ENDP
END
