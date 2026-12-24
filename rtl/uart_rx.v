
`timescale 1ns/1ps

module uart_rx #(
    parameter integer CLOCK_FREQ = 50000000,
    parameter integer BAUD_RATE  = 9600,
    parameter integer PARITY_MODE = 0
)(
    input wire clk,
    input wire reset,
    input wire rx_serial,

    output reg [7:0] rx_data,
    output reg rx_valid,
    output wire rx_busy,
    output reg framing_error,
    output reg parity_error
);

    // Parity modes
    localparam PARITY_NONE = 0;
    localparam PARITY_EVEN = 1;
    localparam PARITY_ODD  = 2;

    // Safe baud timing parameters
    localparam integer SAFE_CLOCK_FREQ =
        (CLOCK_FREQ > 0) ? CLOCK_FREQ : 1;

    localparam integer SAFE_BAUD_RATE =
        (BAUD_RATE > 0) ? BAUD_RATE : 1;

    localparam integer RAW_CLKS_PER_BIT =
        SAFE_CLOCK_FREQ / SAFE_BAUD_RATE;

    // Minimum 4 clock cycles per UART bit
    localparam integer CLKS_PER_BIT =
        (RAW_CLKS_PER_BIT >= 4) ? RAW_CLKS_PER_BIT : 4;

    localparam integer HALF_BIT_CLKS =
        CLKS_PER_BIT / 2;

    // Simulation-time parameter validation
`ifndef SYNTHESIS
    initial begin

        if (CLOCK_FREQ <= 0)
            $fatal(1, "ERROR: CLOCK_FREQ must be greater than zero");

        if (BAUD_RATE <= 0)
            $fatal(1, "ERROR: BAUD_RATE must be greater than zero");

        if (CLOCK_FREQ < BAUD_RATE)
            $fatal(1, "ERROR: BAUD_RATE cannot exceed CLOCK_FREQ");

        if (RAW_CLKS_PER_BIT < 4)
            $fatal(1, "ERROR: Minimum 4 clock cycles per UART bit required");

        if ((PARITY_MODE != PARITY_NONE) &&
            (PARITY_MODE != PARITY_EVEN) &&
            (PARITY_MODE != PARITY_ODD))
            $fatal(1, "ERROR: Invalid PARITY_MODE");

    end
`endif

    // Two-flip-flop synchronizer and edge detection
    reg rx_meta;
    reg rx_sync;
    reg rx_sync_d;

    always @(posedge clk or posedge reset) begin

        if (reset) begin
            rx_meta   <= 1'b1;
            rx_sync   <= 1'b1;
            rx_sync_d <= 1'b1;
        end

        else begin
            rx_meta   <= rx_serial;
            rx_sync   <= rx_meta;
            rx_sync_d <= rx_sync;
        end

    end

    // Receiver states
    localparam IDLE   = 3'b000;
    localparam START  = 3'b001;
    localparam DATA   = 3'b010;
    localparam PARITY = 3'b011;
    localparam STOP   = 3'b100;

    reg [2:0] state;
    reg [31:0] clock_count;
    reg [2:0] bit_index;
    reg [7:0] shift_reg;
    reg parity_bad;

    // Receiver busy status
    assign rx_busy = (state != IDLE);

    always @(posedge clk or posedge reset) begin

        if (reset) begin
            state         <= IDLE;
            clock_count   <= 0;
            bit_index     <= 0;
            shift_reg     <= 8'b0;
            parity_bad    <= 1'b0;
            rx_data       <= 8'b0;
            rx_valid      <= 1'b0;
            framing_error <= 1'b0;
            parity_error  <= 1'b0;
        end

        else begin

            // Status signals are one-clock-cycle pulses
            rx_valid      <= 1'b0;
            framing_error <= 1'b0;
            parity_error  <= 1'b0;

            case (state)

                // Wait for a new falling edge
                IDLE: begin
                    clock_count <= 0;

                    if ((rx_sync_d == 1'b1) &&
                        (rx_sync == 1'b0)) begin

                        state <= START;
                        parity_bad <= 1'b0;
                    end
                end

                // Confirm start bit at its midpoint
                START: begin

                    if (clock_count == HALF_BIT_CLKS - 1) begin
                        clock_count <= 0;

                        if (rx_sync == 1'b0) begin
                            state <= DATA;
                            bit_index <= 0;
                        end

                        else begin
                            state <= IDLE;
                        end
                    end

                    else begin
                        clock_count <= clock_count + 1'b1;
                    end

                end

                // Receive eight data bits, LSB first
                DATA: begin

                    if (clock_count == CLKS_PER_BIT - 1) begin
                        clock_count <= 0;

                        shift_reg[bit_index] <= rx_sync;

                        if (bit_index == 7) begin

                            if (PARITY_MODE == PARITY_NONE)
                                state <= STOP;

                            else
                                state <= PARITY;

                        end

                        else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end

                    else begin
                        clock_count <= clock_count + 1'b1;
                    end

                end

                // Receive and check parity bit
                PARITY: begin

                    if (clock_count == CLKS_PER_BIT - 1) begin
                        clock_count <= 0;

                        if (PARITY_MODE == PARITY_EVEN) begin
                            parity_bad <=
                                (rx_sync != (^shift_reg));
                        end

                        else if (PARITY_MODE == PARITY_ODD) begin
                            parity_bad <=
                                (rx_sync != (~^shift_reg));
                        end

                        state <= STOP;
                    end

                    else begin
                        clock_count <= clock_count + 1'b1;
                    end

                end

                // Check stop bit and complete reception
                STOP: begin

                    if (clock_count == CLKS_PER_BIT - 1) begin
                        clock_count <= 0;
                        state <= IDLE;

                        if (parity_bad)
                            parity_error <= 1'b1;

                        if (rx_sync == 1'b1) begin
                            rx_data <= shift_reg;
                            rx_valid <= 1'b1;
                        end

                        else begin
                            framing_error <= 1'b1;
                        end

                    end

                    else begin
                        clock_count <= clock_count + 1'b1;
                    end

                end

                default: begin
                    state <= IDLE;
                    clock_count <= 0;
                end

            endcase
        end
    end

endmodule
