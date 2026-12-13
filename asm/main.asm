; ParkPulse - COAL Semester Project (Fall 2026)
; GitHub: ADD_REPOSITORY_URL_HERE
; Build with Visual Studio MASM32 + Irvine32 (32-bit x86).
.386
.model flat, stdcall
.stack 4096
include Irvine32.inc
PARKPULSE_MAIN EQU 1
include data.inc

.data
PUBLIC parkingSlots, TotalRevenue, NextTicketID
parkingSlots ParkingSlot 100 DUP(<>)
TotalRevenue DWORD 0
NextTicketID DWORD 1001
cmd DWORD ?

.code
main PROC
    call LoadRecords
    call PP_ReadInt
    mov cmd,eax
    cmp eax,1
    je doPark
    cmp eax,2
    je doExit
    cmp eax,3
    je doMap
    cmp eax,4
    je doSearch
    cmp eax,5
    je doStats
    cmp eax,6
    je doSort
    cmp eax,7
    je doAdvance
    cmp eax,8
    je doFine
    jmp invalidCmd
doPark:
    call ParkVehicle
    jmp finish
doExit:
    call ExitVehicle
    jmp finish
doMap:
    call PrintFullMap
    jmp finish
doSearch:
    call SearchVehicle
    jmp finish
doStats:
    call PrintLiveStats
    jmp finish
doSort:
    call SortOccupied
    jmp finish
doAdvance:
    call AdvanceTime
    jmp finish
doFine:
    call AddFine
    jmp finish
invalidCmd:
    mov edx,OFFSET errInvalid
    call PP_WriteString
finish:
    call SaveRecords
    exit
main ENDP

.data
errInvalid BYTE "ERR|INVALID",0
END main
