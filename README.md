# ParkPulse — COAL Lab Semester Project (Fall 2026)

## Project contents
- `asm/` — modular 32-bit MASM/Irvine32 backend (`main.asm`, `file_io.asm`, `parking_core.asm`, `search_sort.asm`, `data.inc`).
- `web/index.html` — the ParkPulse dashboard, wired to the MASM backend through the Flask bridge (with browser-demo fallback).
- `app.py` — local Flask bridge exposing `/api/command` and serving the dashboard.
- `state/<mall-id>/parking.txt` — created automatically; each mall gets a separate persistent backend state.
- `build.bat` — MASM compile/link script.
- `docs/` — project report and test plan.

## Pipe-safe console I/O (`asm/io_pipe.asm`)
Irvine32's `ReadInt` / `ReadString` / `WriteString` only work on a real console window; when Flask launches `parking.exe` through pipes they silently return nothing. `io_pipe.asm` provides `PP_ReadInt`, `PP_ReadString`, `PP_WriteString`, `PP_WriteDec` and `PP_Crlf` built on `ReadFile`/`WriteFile`, which work with pipes and with a normal console. Irvine32 is still used for the file routines (`OpenInputFile`, `ReadFromFile`, ...).

## Dashboard <-> MASM integration
`web/index.html` now calls the Flask bridge (`/api/command`), so `asm\parking.exe` is the source of truth when the server is running. The header badge shows **🟢 MASM backend** (connected) or **⚪ Browser demo** (fallback when `app.py` / `parking.exe` is not available).

| Dashboard action | MASM command |
|---|---|
| Check-in | 1 Park (slot allocation, ticket ID, duplicate-plate check) |
| Checkout | 8 Add fine (unpaid challans + late fees, if any) then 2 Exit (hourly billing) |
| +1 Hour button | 7 Advance time (all 30 malls) |
| Load / refresh a mall | 3 Full map + 5 Live stats (slots, hours, revenue) |

What stays in the browser (not stored in MASM): driver name, CNIC, phone, operator, SMS challans/payments, exit history, audit log, chatbot. Browser-side records are kept in `localStorage` and matched to MASM tickets, so a page reload keeps everything; the audit log is not persisted.

Notes for the viva:
- In backend mode the browser-only demo seed cars are dropped, and parking fees follow MASM's billed hours (min 1 hour, +1 each time the +1 Hour button is pressed), not the wall clock.
- Each of the 30 malls has its own `state/<mall-id>/parking.txt`; calls are serialized per mall.
- Opening `index.html` straight from disk (not via `python app.py`) uses the browser-only demo mode.

## Requirements
- Windows 10/11, 32-bit MASM toolchain (ML.EXE and LINK.EXE), Irvine32 library.
- Visual Studio Developer Command Prompt with MASM tools available on PATH.
- Python 3.10+.

## Build MASM backend
1. Install/configure the course MASM32 + Irvine32 environment used in the lab.
2. Ensure `Irvine32.inc` and `Irvine32.lib` are in `C:\\Irvine`, or set the `IRVINE` environment variable to their folder.
3. Open a Developer Command Prompt in this folder.
4. Run `build.bat`.
5. Confirm `asm\\parking.exe` was created. The source is 32-bit; do not build as x64.

## Run the dashboard and API bridge
1. Run `python -m pip install -r requirements.txt`.
2. Run `python app.py` (or `run_dashboard.bat`).
3. Open `http://127.0.0.1:5000`.
4. Check `http://127.0.0.1:5000/api/health`.

## Backend API
POST JSON to `http://127.0.0.1:5000/api/command`.

```json
{"mall_id":"centaurus","command":1,"fields":["ICT-402",1,2]}
```
Commands and fields:
| Command | Fields |
|---|---|
| 1 Park | `[plate, categoryCode, vehicleTypeCode]` |
| 2 Exit | `[ticketId]` |
| 3 Full map | `[]` |
| 4 Search | `[searchType, query]` (1 plate, 2 ticket, 3 slot) |
| 5 Live stats | `[]` |
| 6 Sort occupied | `[sortBy]` (1 slot, 2 ticket, 3 category) |
| 7 Advance time | `[]` |
| 8 Add fine | `[slotId, amount]` |

Example with curl:
```bash
curl -X POST http://127.0.0.1:5000/api/command ^
  -H "Content-Type: application/json" ^
  -d "{\\"mall_id\\":\\"centaurus\\",\\"command\\":1,\\"fields\\":[\\"ICT-402\\",1,2]}"
```
Each response contains an `output` array with the MASM stdout lines. The MASM contract uses `|`-separated fields and `ERR|...` errors.

## Category and vehicle codes
- Category 1: Male / Normal, slots 1–40
- Category 4: Female Reserved, slots 41–80
- Category 2: Senior Citizen, slots 81–90
- Category 3: Disabled Access, slots 91–100
- Vehicle 1 Motorbike Rs.50/hour; 2 Sedan Rs.100/hour; 3 EV/VIP Rs.120/hour; 4 SUV/4x4 Rs.150/hour.

## Current backend behavior
- 100 `ParkingSlot` structures, category-specific first-free allocation, duplicate plate rejection.
- Ticket IDs begin at 1001 and increment.
- Exit bills at least one hour; each `Advance Time` increments active vehicles by one billable hour.
- Fines accumulate on occupied bays and are included in exit totals.
- Search by plate/ticket/slot; live occupied/free/revenue/overstay stats; sort occupied records by slot/ticket/category.
- Binary record persistence plus revenue and next-ticket metadata in `parking.txt` (the file is binary despite its `.txt` extension).
- Command-line output is intentionally plain and pipe-delimited for the Python bridge.

## Limitations to explain honestly
- The contract's park response example includes a clock time. This implementation currently returns `00:00` as a placeholder timestamp.
- `Advance Time` is a viva/demo hour counter, not a wall-clock stopwatch.
- Driver name, CNIC, phone, SMS delivery, challan grace-period workflow, login roles, audit log, analytics and cross-mall chatbot remain front-end prototype responsibilities and are not stored in MASM.
- The 30 malls are independent through separate state folders; the dashboard calls the bridge for check-in, checkout, +1 Hour and state refresh.
- No external payment/SMS provider is connected; the website's SMS/payment screens are simulations.

## Viva preparation
Be ready to explain the `ParkingSlot` structure, array indexing (`index * TYPE ParkingSlot`), category ranges, duplicate search, ticket generation, hourly rate selection, fine accumulation, bubble sort, file persistence, procedures, stack preservation via `USES`, and how Flask sends one line per argument to the executable.

## Academic integrity
The course brief explicitly warns that AI-generated code you cannot explain may be penalized. Treat this as a scaffold to compile, test and understand with your partner and instructor. Do not submit until every module compiles in your actual lab environment and the behavior is verified.
