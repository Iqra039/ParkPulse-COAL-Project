
; ParkPulse shared data declarations.

ParkingSlot STRUCT
    SlotID      DWORD ?
    Category    DWORD ?
    Status      DWORD ?
    Plate       BYTE 16 DUP(?)
    TicketID    DWORD ?
    VehicleType DWORD ?
    HoursParked DWORD ?
    FineAmount  DWORD ?
ParkingSlot ENDS

IFNDEF PARKPULSE_MAIN
    EXTERN parkingSlots:BYTE
    EXTERN TotalRevenue:DWORD
    EXTERN NextTicketID:DWORD
ENDIF

IFNDEF FILE_IO_MODULE
    LoadRecords PROTO
    SaveRecords PROTO
ENDIF

IFNDEF PARKING_CORE_MODULE
    ParkVehicle PROTO
    ExitVehicle PROTO
    AdvanceTime PROTO
    AddFine PROTO
    PrintFullMap PROTO
ENDIF

IFNDEF SEARCH_SORT_MODULE
    SearchVehicle PROTO
    PrintLiveStats PROTO
    SortOccupied PROTO
ENDIF

PP_ReadInt PROTO
PP_ReadString PROTO
PP_WriteString PROTO
PP_WriteDec PROTO
PP_Crlf PROTO
