; Binary persistence for the 100 ParkingSlot records.
.386
.model flat, stdcall
include Irvine32.inc
FILE_IO_MODULE EQU 1
include data.inc
.data
stateFile BYTE "parking.txt",0
.code
LoadRecords PROC USES eax ebx ecx edx esi edi
    mov ecx,100
    mov ebx,1
    mov esi,OFFSET parkingSlots
initLoop:
    mov (ParkingSlot PTR [esi]).SlotID,ebx
    mov (ParkingSlot PTR [esi]).Category,1
    cmp ebx,40
    jbe catReady
    cmp ebx,80
    jbe femaleCat
    cmp ebx,90
    jbe seniorCat
    mov (ParkingSlot PTR [esi]).Category,3
    jmp catReady
femaleCat:
    mov (ParkingSlot PTR [esi]).Category,4
    jmp catReady
seniorCat:
    mov (ParkingSlot PTR [esi]).Category,2
catReady:
    mov (ParkingSlot PTR [esi]).Status,0
    mov (ParkingSlot PTR [esi]).TicketID,0
    mov (ParkingSlot PTR [esi]).VehicleType,0
    mov (ParkingSlot PTR [esi]).HoursParked,0
    mov (ParkingSlot PTR [esi]).FineAmount,0
    lea edi,[esi+ParkingSlot.Plate]
    push ecx
    mov ecx,16
clearPlate:
    mov BYTE PTR [edi],0
    inc edi
    loop clearPlate
    pop ecx
    add esi,TYPE ParkingSlot
    inc ebx
    loop initLoop

    mov edx,OFFSET stateFile
    call OpenInputFile
    cmp eax,INVALID_HANDLE_VALUE
    je loadDone
    mov ebx,eax
    mov edx,OFFSET parkingSlots
    mov ecx,100 * SIZEOF ParkingSlot
    call ReadFromFile
    mov eax,ebx
    mov edx,OFFSET TotalRevenue
    mov ecx,8
    call ReadFromFile
    mov eax,ebx
    call CloseFile
loadDone:
    ret
LoadRecords ENDP

SaveRecords PROC USES eax ebx ecx edx esi edi
    mov edx,OFFSET stateFile
    call CreateOutputFile
    cmp eax,INVALID_HANDLE_VALUE
    je saveDone
    mov ebx,eax
    mov edx,OFFSET parkingSlots
    mov ecx,100 * SIZEOF ParkingSlot
    call WriteToFile
    mov eax,ebx
    mov edx,OFFSET TotalRevenue
    mov ecx,8
    call WriteToFile
    mov eax,ebx
    call CloseFile
saveDone:
    ret
SaveRecords ENDP
END
