
`timescale 1ns/1ps

module baud_generator #(
    parameter integer CLOCK_FREQ = 50000000,
    parameter integer BAUD_RATE  = 9600
)(
    input wire clk,
    input wire reset,
    output reg baud_tick
);

    // Protect elaboration from invalid parameters.
    localparam integer SAFE_CLOCK_FREQ =
        (CLOCK_FREQ > 0) ? CLOCK_FREQ : 1;

    localparam integer SAFE_BAUD_RATE =
        (BAUD_RATE > 0) ? BAUD_RATE : 1;

    // Calculate clock cycles required for one UART bit.
    localparam integer RAW_CLKS_PER_BIT =
        SAFE_CLOCK_FREQ / SAFE_BAUD_RATE;

    // Use a safe value if the configuration is invalid.
    // Simulation-time checks below will reject that configuration.
    localparam integer CLKS_PER_BIT =
        (RAW_CLKS_PER_BIT >= 4) ? RAW_CLKS_PER_BIT : 4;

    // Calculate the minimum counter width.
    localparam integer COUNTER_WIDTH =
        $clog2(CLKS_PER_BIT);

    reg [COUNTER_WIDTH-1:0] count;

    // Parameter validation for simulation.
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
    end
`endif

    // Baud tick generation.
    always @(posedge clk or posedge reset) begin

        if (reset) begin
            count <= 0;
            baud_tick <= 0;
        end

        else begin

            if (count == CLKS_PER_BIT - 1) begin
                count <= 0;
                baud_tick <= 1'b1;
            end

            else begin
                count <= count + 1'b1;
                baud_tick <= 1'b0;
            end

        end
    end

endmodule
