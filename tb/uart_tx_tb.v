`timescale 1ns/1ps

module uart_tx_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;
    reg baud_tick;

    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    // Connect UART transmitter
    uart_tx dut (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    // Generate clock
    always #5 clk = ~clk;

    // Generate one baud tick
    task baud_pulse;
        begin
            @(negedge clk);
            baud_tick = 1'b1;

            @(negedge clk);
            baud_tick = 1'b0;

            #1;
        end
    endtask

    // Test UART transmission
    initial begin

        clk = 0;
        reset = 1;
        tx_start = 0;
        tx_data = 0;
        baud_tick = 0;

        #20;
        reset = 0;

        // Send hexadecimal A5
        @(negedge clk);
        tx_data = 8'hA5;
        tx_start = 1;

        @(negedge clk);
        tx_start = 0;

        #1;

        if (tx_busy !== 1'b1) begin
            $display("FAIL: Transmitter did not become busy");
            $finish;
        end

        // Check start bit
        baud_pulse;

        if (tx_serial !== 1'b0) begin
            $display("FAIL: Start bit incorrect");
            $finish;
        end

        $display("PASS: Start bit");

        // Check data bit 0
        baud_pulse;
        if (tx_serial !== 1'b1) begin
            $display("FAIL: Data bit 0");
            $finish;
        end
        $display("PASS: Data bit 0");

        // Check data bit 1
        baud_pulse;
        if (tx_serial !== 1'b0) begin
            $display("FAIL: Data bit 1");
            $finish;
        end
        $display("PASS: Data bit 1");

        // Check data bit 2
        baud_pulse;
        if (tx_serial !== 1'b1) begin
            $display("FAIL: Data bit 2");
            $finish;
        end
        $display("PASS: Data bit 2");

        // Check data bit 3
        baud_pulse;
        if (tx_serial !== 1'b0) begin
            $display("FAIL: Data bit 3");
            $finish;
        end
        $display("PASS: Data bit 3");

        // Check data bit 4
        baud_pulse;
        if (tx_serial !== 1'b0) begin
            $display("FAIL: Data bit 4");
            $finish;
        end
        $display("PASS: Data bit 4");

        // Check data bit 5
        baud_pulse;
        if (tx_serial !== 1'b1) begin
            $display("FAIL: Data bit 5");
            $finish;
        end
        $display("PASS: Data bit 5");

        // Check data bit 6
        baud_pulse;
        if (tx_serial !== 1'b0) begin
            $display("FAIL: Data bit 6");
            $finish;
        end
        $display("PASS: Data bit 6");

        // Check data bit 7
        baud_pulse;
        if (tx_serial !== 1'b1) begin
            $display("FAIL: Data bit 7");
            $finish;
        end
        $display("PASS: Data bit 7");

        // Check stop bit
        baud_pulse;

        if (tx_serial !== 1'b1) begin
            $display("FAIL: Stop bit");
            $finish;
        end

        $display("PASS: Stop bit");

        // Check transmission completion
        baud_pulse;

        if (tx_done !== 1'b1 || tx_busy !== 1'b0) begin
            $display("FAIL: Transmission completion");
            $finish;
        end

        $display("--------------------------------");
        $display("UART TX TEST PASSED");
        $display("Transmitted data: 0xA5");
        $display("Frame format: 8N1");
        $display("--------------------------------");

        $finish;
    end

    // Save simulation waveform
    initial begin
        $dumpfile("sim/waves/uart_tx.vcd");
        $dumpvars(0, uart_tx_tb);
    end

    // Display signal changes
    initial begin
        $monitor("Time=%0t | TX=%b | Busy=%b | Done=%b",
                 $time, tx_serial, tx_busy, tx_done);
    end

endmodule