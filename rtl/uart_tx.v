
`timescale 1ns/1ps

module uart_tx #(
    parameter integer PARITY_MODE = 0
)(
    input wire clk,
    input wire reset,

    input wire tx_start,
    input wire [7:0] tx_data,

    input wire baud_tick,

    output reg tx_serial,
    output wire tx_busy,
    output reg tx_done
);

    // Parity modes
    localparam PARITY_NONE = 0;
    localparam PARITY_EVEN = 1;
    localparam PARITY_ODD  = 2;

    // UART transmitter states
    localparam IDLE       = 3'b000;
    localparam START      = 3'b001;
    localparam DATA       = 3'b010;
    localparam PARITY     = 3'b011;
    localparam STOP_START = 3'b100;
    localparam STOP       = 3'b101;

    reg [2:0] state;
    reg [7:0] shift_reg;
    reg [3:0] bit_index;
    reg parity_bit;

    // Validate parity configuration during simulation
`ifndef SYNTHESIS
    initial begin
        if ((PARITY_MODE != PARITY_NONE) &&
            (PARITY_MODE != PARITY_EVEN) &&
            (PARITY_MODE != PARITY_ODD))
            $fatal(1, "ERROR: Invalid PARITY_MODE in UART TX");
    end
`endif

    // Transmitter busy status
    assign tx_busy = (state != IDLE);

    always @(posedge clk or posedge reset) begin

        if (reset) begin
            state      <= IDLE;
            shift_reg  <= 8'b0;
            bit_index  <= 0;
            parity_bit <= 1'b0;
            tx_serial  <= 1'b1;
            tx_done    <= 1'b0;
        end

        else begin

            tx_done <= 1'b0;

            case (state)

                // Wait for transmission request
                IDLE: begin
                    tx_serial <= 1'b1;

                    if (tx_start) begin
                        shift_reg <= tx_data;
                        bit_index <= 0;

                        // Calculate parity
                        if (PARITY_MODE == PARITY_EVEN)
                            parity_bit <= ^tx_data;

                        else if (PARITY_MODE == PARITY_ODD)
                            parity_bit <= ~^tx_data;

                        else
                            parity_bit <= 1'b0;

                        state <= START;
                    end
                end

                // Send start bit
                START: begin
                    if (baud_tick) begin
                        tx_serial <= 1'b0;
                        state <= DATA;
                    end
                end

                // Send eight data bits, LSB first
                DATA: begin
                    if (baud_tick) begin
                        tx_serial <= shift_reg[0];
                        shift_reg <= {1'b0, shift_reg[7:1]};

                        if (bit_index == 7) begin
                            if (PARITY_MODE == PARITY_NONE)
                                state <= STOP_START;
                            else
                                state <= PARITY;
                        end

                        else begin
                            bit_index <= bit_index + 1'b1;
                        end
                    end
                end

                // Send parity bit
                PARITY: begin
                    if (baud_tick) begin
                        tx_serial <= parity_bit;
                        state <= STOP_START;
                    end
                end

                // Start the stop-bit interval
                STOP_START: begin
                    if (baud_tick) begin
                        tx_serial <= 1'b1;
                        state <= STOP;
                    end
                end

                // Complete transmission after stop-bit interval
                STOP: begin
                    if (baud_tick) begin
                        tx_done <= 1'b1;
                        state <= IDLE;
                    end
                end

                default: begin
                    state <= IDLE;
                    tx_serial <= 1'b1;
                end

            endcase
        end
    end

endmodule
