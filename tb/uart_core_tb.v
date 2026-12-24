
`timescale 1ns/1ps

module uart_core_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire serial_line;

    wire tx_busy;
    wire tx_done;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;
    wire parity_error;

    // Complete UART IP Core
    // Default configuration: 8N1
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(0)
    ) dut (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(serial_line),
        .tx_busy(tx_busy),
        .tx_done(tx_done),

        .rx_serial(serial_line),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_busy(rx_busy),
        .framing_error(framing_error),
        .parity_error(parity_error)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Transmit one byte and verify reception
    task send_and_check;
        input [7:0] expected_data;

        begin
            // Start transmission
            @(negedge clk);
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for receiver to finish
            wait (rx_valid === 1'b1);
            #1;

            // Check received data
            if (rx_data !== expected_data) begin
                $display("FAIL: Sent 0x%h, Received 0x%h",
                         expected_data, rx_data);
                $finish;
            end

            // Check error flags
            if (framing_error !== 1'b0 ||
                parity_error !== 1'b0) begin

                $display("FAIL: Unexpected receiver error");
                $finish;
            end

            $display("PASS: UART Core transmitted and received 0x%h",
                     rx_data);

            // Wait until transmitter returns to idle
            wait (tx_busy === 1'b0);
            @(negedge clk);
        end
    endtask

    // Main test sequence
    initial begin
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART CORE TEST STARTED");
        $display("Configuration: 8N1");
        $display("--------------------------------");

        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'h3C);
        send_and_check(8'hA5);

        $display("--------------------------------");
        $display("ALL UART CORE TESTS PASSED");
        $display("Total bytes tested: 5");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_core.vcd");
        $dumpvars(0, uart_core_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
