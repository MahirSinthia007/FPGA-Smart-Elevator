// Four-floor elevator controller, synthesizable Verilog-2001.
// Set STEP_CYCLES to your board clock frequency for 1-second steps.
module elevator_controller #(
    parameter integer STEP_CYCLES = 50_000_000
)(
    input wire clk,
    input wire reset,                 // active high
    input wire [3:0] request_sw,       // raise switch to submit a request
    output reg [6:0] hex0,            // active LOW, gfedcba
    output wire moving_up,
    output wire moving_down,
    output wire door_open,
    output wire [3:0] pending_led,
    output wire [1:0] current_floor
);
    localparam IDLE = 2'd0, UP = 2'd1, DOWN = 2'd2, DOOR = 2'd3;

    reg [1:0] state, state_d;
    reg [1:0] floor, floor_d;
    reg [3:0] pending, pending_d;
    reg door_elapsed, door_elapsed_d;
    reg [31:0] count;
    reg [3:0] req_meta, req_sync, req_prev;
    wire [3:0] new_requests = req_sync & ~req_prev;
    wire tick = (count == STEP_CYCLES - 1);

    reg above, below;
    integer i;

    // Synchronize switch inputs and detect a low-to-high transition.
    // Mechanical switches should be toggled cleanly; repeated pulses
    // for the same floor are merged into its single pending bit.
    always @(posedge clk) begin
        if (reset) begin
            req_meta <= 0;
            req_sync <= 0;
            req_prev <= 0;
            count <= 0;
        end else begin
            req_meta <= request_sw;
            req_sync <= req_meta;
            req_prev <= req_sync;
            if (tick) count <= 0;
            else count <= count + 1'b1;
        end
    end

    // Request memory and FSM next-state logic.
    always @* begin
        state_d = state;
        floor_d = floor;
        pending_d = pending | new_requests;
        door_elapsed_d = door_elapsed;
        above = 1'b0;
        below = 1'b0;

        for (i = 0; i < 4; i = i + 1) begin
            if (pending_d[i] && i > floor) above = 1'b1;
            if (pending_d[i] && i < floor) below = 1'b1;
        end

        // A request for the current floor is served while its door is open.
        if (state == DOOR)
            pending_d[floor] = 1'b0;

        if (tick) begin
            case (state)
                IDLE: begin
                    if (pending_d[floor]) begin
                        pending_d[floor] = 1'b0;
                        state_d = DOOR;
                        door_elapsed_d = 1'b0;
                    end else if (above) state_d = UP;
                    else if (below) state_d = DOWN;
                end

                UP: begin
                    if (pending_d[floor]) begin
                        pending_d[floor] = 1'b0;
                        state_d = DOOR;
                        door_elapsed_d = 1'b0;
                    end else if (above && floor < 2'd3) begin
                        floor_d = floor + 2'd1;
                        if (pending_d[floor + 2'd1]) begin
                            pending_d[floor + 2'd1] = 1'b0;
                            state_d = DOOR;
                            door_elapsed_d = 1'b0;
                        end
                    end else if (below) state_d = DOWN;
                    else state_d = IDLE;
                end

                DOWN: begin
                    if (pending_d[floor]) begin
                        pending_d[floor] = 1'b0;
                        state_d = DOOR;
                        door_elapsed_d = 1'b0;
                    end else if (below && floor > 2'd0) begin
                        floor_d = floor - 2'd1;
                        if (pending_d[floor - 2'd1]) begin
                            pending_d[floor - 2'd1] = 1'b0;
                            state_d = DOOR;
                            door_elapsed_d = 1'b0;
                        end
                    end else if (above) state_d = UP;
                    else state_d = IDLE;
                end

                DOOR: begin
                    if (door_elapsed) begin
                        door_elapsed_d = 1'b0;
                        if (above) state_d = UP;
                        else if (below) state_d = DOWN;
                        else state_d = IDLE;
                    end else door_elapsed_d = 1'b1;
                end
                default: begin
                    state_d = IDLE;
                    floor_d = 0;
                    door_elapsed_d = 0;
                end
            endcase
        end
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            floor <= 0;
            pending <= 0;
            door_elapsed <= 0;
        end else begin
            state <= state_d;
            floor <= floor_d;
            pending <= pending_d;
            door_elapsed <= door_elapsed_d;
        end
    end

    assign moving_up = (state == UP);
    assign moving_down = (state == DOWN);
    assign door_open = (state == DOOR);
    assign pending_led = pending;
    assign current_floor = floor;

    always @* begin
        case (floor)
            2'd0: hex0 = 7'b1000000;
            2'd1: hex0 = 7'b1111001;
            2'd2: hex0 = 7'b0100100;
            2'd3: hex0 = 7'b0110000;
            default: hex0 = 7'b1111111;
        endcase
    end
endmodule
