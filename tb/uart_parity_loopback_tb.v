
`timescale 1ns/1ps

module uart_parity_loopback_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire baud_tick;

    wire even_tx_serial;
    wire odd_tx_serial;

    wire even_tx_busy;
    wire odd_tx_busy;

    wire even_tx_done;
    wire odd_tx_done;

    wire [7:0] even_rx_data;
    wire [7:0] odd_rx_data;

    wire even_rx_valid;
    wire odd_rx_valid;

    wire even_rx_busy;
    wire odd_rx_busy;

    wire even_parity_error;
    wire odd_parity_error;

    wire even_framing_error;
    wire odd_framing_error;

    // Real baud generator
    baud_generator #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) baud_gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    // Even parity transmitter: 8E1
    uart_tx #(
        .PARITY_MODE(1)
    ) tx_even (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(even_tx_serial),
        .tx_busy(even_tx_busy),
        .tx_done(even_tx_done)
    );

    // Odd parity transmitter: 8O1
    uart_tx #(
        .PARITY_MODE(2)
    ) tx_odd (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(odd_tx_serial),
        .tx_busy(odd_tx_busy),
        .tx_done(odd_tx_done)
    );

    // Even parity receiver: 8E1
    uart_rx #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(1)
    ) rx_even (
        .clk(clk),
        .reset(reset),
        .rx_serial(even_tx_serial),
        .rx_data(even_rx_data),
        .rx_valid(even_rx_valid),
        .rx_busy(even_rx_busy),
        .framing_error(even_framing_error),
        .parity_error(even_parity_error)
    );

    // Odd parity receiver: 8O1
    uart_rx #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(2)
    ) rx_odd (
        .clk(clk),
        .reset(reset),
        .rx_serial(odd_tx_serial),
        .rx_data(odd_rx_data),
        .rx_valid(odd_rx_valid),
        .rx_busy(odd_rx_busy),
        .framing_error(odd_framing_error),
        .parity_error(odd_parity_error)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Transmit one byte and verify both receivers
    task send_and_check;
        input [7:0] expected_data;

        begin
            // Start both transmissions
            @(negedge clk);
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            #1;

            if (even_tx_busy !== 1'b1 ||
                odd_tx_busy !== 1'b1) begin
                $display("FAIL: Transmitters did not become busy");
                $finish;
            end

            // Wait for both receivers to complete reception
            wait (even_rx_valid === 1'b1 &&
                  odd_rx_valid === 1'b1);

            #1;

            // Compare received data
            if (even_rx_data !== expected_data ||
                odd_rx_data !== expected_data) begin

                $display("FAIL: Data mismatch for 0x%h", expected_data);
                $display("Even RX = 0x%h", even_rx_data);
                $display("Odd RX  = 0x%h", odd_rx_data);
                $finish;
            end

            // Check parity errors
            if (even_parity_error !== 1'b0 ||
                odd_parity_error !== 1'b0) begin

                $display("FAIL: Unexpected parity error");
                $finish;
            end

            // Check framing errors
            if (even_framing_error !== 1'b0 ||
                odd_framing_error !== 1'b0) begin

                $display("FAIL: Unexpected framing error");
                $finish;
            end

            $display("PASS: Data=0x%h | Even parity OK | Odd parity OK",
                     expected_data);

            // Wait for both transmitters to finish
            wait (even_tx_busy === 1'b0 &&
                  odd_tx_busy === 1'b0);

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
        $display("UART PARITY LOOPBACK TEST STARTED");
        $display("--------------------------------");

        send_and_check(8'h00);
        send_and_check(8'h01);
        send_and_check(8'hA5);
        send_and_check(8'hFF);

        $display("--------------------------------");
        $display("ALL PARITY LOOPBACK TESTS PASSED");
        $display("Even parity: 8E1");
        $display("Odd parity: 8O1");
        $display("Total bytes tested: 4");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_parity_loopback.vcd");
        $dumpvars(0, uart_parity_loopback_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
