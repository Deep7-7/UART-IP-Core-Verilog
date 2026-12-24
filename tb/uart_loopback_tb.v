
`timescale 1ns/1ps

module uart_loopback_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire baud_tick;
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;

    // Baud generator
    baud_generator #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) baud_gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    // UART transmitter
    uart_tx tx_inst (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // UART receiver
    uart_rx #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) rx_inst (
        .clk(clk),
        .reset(reset),
        .rx_serial(tx_serial),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_busy(rx_busy),
        .framing_error(framing_error)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Send one byte and check the received result
    task send_and_check;
        input [7:0] expected_data;

        begin
            // Start transmission
            @(negedge clk);
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for RX to finish receiving the byte
            wait (rx_valid === 1'b1);
            #1;

            // Compare transmitted and received data
            if (rx_data !== expected_data) begin
                $display("FAIL: Sent 0x%h, Received 0x%h",
                         expected_data, rx_data);
                $finish;
            end

            if (framing_error !== 1'b0) begin
                $display("FAIL: Unexpected framing error");
                $finish;
            end

            $display("PASS: Sent 0x%h | Received 0x%h",
                     expected_data, rx_data);

            // Wait until transmitter becomes idle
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
        $display("UART TX-RX LOOPBACK TEST STARTED");
        $display("--------------------------------");

        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'h3C);
        send_and_check(8'hA5);

        $display("--------------------------------");
        $display("ALL LOOPBACK TESTS PASSED");
        $display("Total bytes transferred: 5");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_loopback.vcd");
        $dumpvars(0, uart_loopback_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
