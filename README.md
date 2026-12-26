# FPGA Smart Elevator Controller

A four-floor elevator controller designed in **Verilog HDL** and synthesized using **Intel Quartus II**. The project demonstrates how digital logic, finite state machines, registers and counters can be combined to implement a practical control system on an FPGA.

The design uses switches to request floors, a seven-segment display to show the current floor, and LEDs to indicate movement and door status. No physical elevator hardware is needed for the demonstration.

## Features

- Four floors (0–3), with floor 0 as the ground floor.
- Four independent floor-request inputs.
- Request memory that stores multiple pending destinations.
- Automatic upward and downward movement.
- Door-open indication for approximately two seconds.
- Seven-segment floor display.
- Reset to the ground floor.
- Configurable movement timing based on the FPGA clock.

## How it works

```mermaid
flowchart TD
    A["Floor request switches"] --> B["Input synchronizer and rising-edge detector"]
    B --> C["4-bit pending request register"]
    C --> D["Elevator FSM"]
    E["FPGA clock"] --> F["Clock counter / tick generator"]
    F --> D
    G["Reset"] --> D
    D --> H["Current floor register"]
    H --> D
    D --> C
    H --> I["Seven-segment decoder"]
    I --> J["HEX0: floor number"]
    D --> K["Movement and door LEDs"]
    C --> L["Pending request LEDs"]
```

When a floor switch changes from OFF to ON, its request is stored. The controller checks whether the requested floors are above or below its current position and chooses a direction. When it reaches a requested floor, it clears that request and opens the door. After the door closes, the controller serves any remaining requests.

A switch can remain ON without continuously requesting the same floor. Turn it OFF and back ON to make another request.

## Finite State Machine

The controller has four states.

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> IDLE: No requests
    IDLE --> UP: Request above
    IDLE --> DOWN: Request below
    IDLE --> DOOR: Current floor requested
    UP --> UP: Continue upward
    DOWN --> DOWN: Continue downward
    UP --> DOOR: Requested floor reached
    DOWN --> DOOR: Requested floor reached
    UP --> DOWN: Only requests below remain
    DOWN --> UP: Only requests above remain
    UP --> IDLE: No requests
    DOWN --> IDLE: No requests
    DOOR --> DOOR: Door timer running
    DOOR --> UP: Timer finished, request above
    DOOR --> DOWN: Timer finished, only request below
    DOOR --> IDLE: Timer finished, no requests
```

| State | Encoding | Function |
| --- | --- | --- |
| IDLE | 00 | Wait for a floor request |
| UP | 01 | Move upward one floor per movement tick |
| DOWN | 10 | Move downward one floor per movement tick |
| DOOR | 11 | Remain at the current floor until the door timer finishes |

The state encodings are defined in the Verilog source; Quartus may choose a different physical encoding during synthesis. A request for the current floor takes priority. When idle or leaving the door state, the controller prefers an upward request if both directions have pending requests.

## Inputs and outputs

Example logical FPGA board assignments:

| Verilog signal | FPGA interface | Purpose |
| --- | --- | --- |
| `clk` | Board oscillator | System clock |
| `reset` | Reset switch | Active-high synchronous reset |
| `request_sw[3:0]` | SW3–SW0 | Request floors 3–0 |
| `hex0[6:0]` | HEX0 | Display current floor (active-low, gfedcba) |
| `moving_up` | LED0 | Elevator moving upward |
| `moving_down` | LED1 | Elevator moving downward |
| `door_open` | LED2 | Door is open |
| `pending_led[3:0]` | LED6–LED3 | Stored floor requests |
| `current_floor[1:0]` | Optional LEDs | Binary floor number |

Physical pin numbers and I/O standards depend on the FPGA board.

## Example demonstration

Start at floor 0 with all request switches OFF, and assert then release reset.

| Step | Action | Expected result |
| --- | --- | --- |
| 1 | Turn SW1 and SW3 ON | Both floor requests are stored |
| 2 | Wait | Elevator travels up to floor 1 |
| 3 | Wait | Door opens at floor 1 and then closes |
| 4 | Wait | Elevator continues through floor 2 to floor 3 |
| 5 | Wait | Door opens at floor 3 and then closes |
| 6 | Turn SW0 ON | Elevator travels downward to floor 0 and opens the door |
| 7 | Turn SW0 OFF, then ON | Door opens again at floor 0 |

Expected sequence:

```text
Ground floor → Floor 1 [OPEN] → Floor 2 → Floor 3 [OPEN]
                                               ↓
Ground floor [OPEN] ← Floor 1 ← Floor 2 ←───────┘
```

The movement and door LEDs are mutually exclusive. Only the door LED is active while the door is open.

## Running the project in Quartus II

1. Open Quartus II and create a new project using the **New Project Wizard**, or open the existing `.qpf` if available.
2. Add `elevator_controller.v` as a design file.
3. Set the top-level design entity to `elevator_controller`.
4. Select the FPGA device corresponding to your development board.
5. Run **Processing → Start Compilation**.
6. Open **Tools → Netlist Viewers → RTL Viewer** to inspect the generated circuit.
7. For hardware demonstrations, use **Assignments → Pin Planner** to assign pins from the board's official pin table and set the appropriate I/O standards.
8. Compile again and program the FPGA using **Tools → Programmer**.

The default clock parameter is intended for a 50 MHz oscillator:

```verilog
parameter integer STEP_CYCLES = 50_000_000
```

For a different board clock, set this value to the clock frequency in Hz to maintain one-second movement ticks. The door remains open for two ticks. Invert the display output if using an active-high seven-segment display.


![alt text](image.png)
This shows the RTL view of the project.

## Concepts demonstrated

- Verilog HDL and RTL design
- Finite state machines (FSM)
- Combinational and sequential logic
- Registers and request storage
- Clock counters and timing control
- Input synchronization and edge detection
- Seven-segment decoding
- FPGA synthesis and resource analysis

## Author

**Mahir Abrar Hasan**  
Computer Science student, BRAC University

Developed as a VLSI and digital hardware design portfolio project.
