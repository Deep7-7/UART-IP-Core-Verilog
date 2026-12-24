
`timescale 1ns/1ps

module uart_tx_integration_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire baud_tick;
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    reg [7:0] captured_data;
    integer i;

    // Real baud generator
    baud_generator #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) baud_gen (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    // UART transmitter
    uart_tx uart_tx_inst (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Wait for one baud tick to be consumed by UART TX
    task wait_for_tx_tick;
        begin
            @(posedge baud_tick);
            @(posedge clk);
            #1;
        end
    endtask

    // Main test
    initial begin
        reset = 1;
        tx_start = 0;
        tx_data = 0;
        captured_data = 0;

        // Apply reset
        repeat (2) @(negedge clk);
        reset = 0;

        // Start transmission
        @(negedge clk);
        tx_data = 8'hA5;
        tx_start = 1;

        @(negedge clk);
        tx_start = 0;

        if (tx_busy !== 1'b1) begin
            $display("FAIL: TX did not become busy");
            $finish;
        end

        $display("PASS: TX started");

        // Check start bit
        wait_for_tx_tick();

        if (tx_serial !== 1'b0) begin
            $display("FAIL: Start bit incorrect");
            $finish;
        end

        $display("PASS: Start bit");

        // Check all 8 data bits, LSB first
        for (i = 0; i < 8; i = i + 1) begin
            wait_for_tx_tick();

            captured_data[i] = tx_serial;

            if (tx_serial !== tx_data[i]) begin
                $display("FAIL: Data bit %0d", i);
                $finish;
            end

            $display("PASS: Data bit %0d = %b", i, tx_serial);
        end

        // Check stop bit
        wait_for_tx_tick();

        if (tx_serial !== 1'b1) begin
            $display("FAIL: Stop bit incorrect");
            $finish;
        end

        $display("PASS: Stop bit");

        // Check completion
        wait_for_tx_tick();

        if (tx_done !== 1'b1 || tx_busy !== 1'b0) begin
            $display("FAIL: Transmission completion");
            $finish;
        end

        if (captured_data !== 8'hA5) begin
            $display("FAIL: Transmitted data mismatch");
            $finish;
        end

        $display("--------------------------------");
        $display("UART TX INTEGRATION TEST PASSED");
        $display("Transmitted data: 0x%h", captured_data);
        $display("Frame format: 8N1");
        $display("Real baud generator: CONNECTED");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_tx_integration.vcd");
        $dumpvars(0, uart_tx_integration_tb);
    end

    // Display signal changes
    initial begin
        $monitor("Time=%0t | Baud Tick=%b | TX=%b | Busy=%b | Done=%b",
                 $time, baud_tick, tx_serial, tx_busy, tx_done);
    end

    // Safety timeout
    initial begin
        #5000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
