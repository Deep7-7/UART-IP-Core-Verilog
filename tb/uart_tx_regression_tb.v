
`timescale 1ns/1ps

module uart_tx_regression_tb;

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

    // Wait for the UART to consume one baud tick
    task wait_for_tx_tick;
        begin
            @(posedge baud_tick);
            @(posedge clk);
            #1;
        end
    endtask

    // Transmit one byte and verify the complete frame
    task transmit_and_check;
        input [7:0] expected_data;

        reg [7:0] captured_data;
        integer bit_no;

        begin
            // Start a new transmission
            @(negedge clk);
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            #1;

            if (tx_busy !== 1'b1) begin
                $display("FAIL: TX did not become busy for 0x%h",
                         expected_data);
                $finish;
            end

            // Check start bit
            wait_for_tx_tick();

            if (tx_serial !== 1'b0) begin
                $display("FAIL: Start bit for 0x%h", expected_data);
                $finish;
            end

            // Check 8 data bits, LSB first
            for (bit_no = 0; bit_no < 8; bit_no = bit_no + 1) begin
                wait_for_tx_tick();

                captured_data[bit_no] = tx_serial;

                if (tx_serial !== expected_data[bit_no]) begin
                    $display("FAIL: Data bit %0d for 0x%h",
                             bit_no, expected_data);
                    $finish;
                end
            end

            // Check stop bit
            wait_for_tx_tick();

            if (tx_serial !== 1'b1) begin
                $display("FAIL: Stop bit for 0x%h", expected_data);
                $finish;
            end

            // Check transmission completion
            wait_for_tx_tick();

            if (tx_done !== 1'b1 || tx_busy !== 1'b0) begin
                $display("FAIL: Completion for 0x%h", expected_data);
                $finish;
            end

            // Check reconstructed data
            if (captured_data !== expected_data) begin
                $display("FAIL: Data mismatch for 0x%h", expected_data);
                $finish;
            end

            $display("PASS: Byte 0x%h transmitted correctly",
                     captured_data);

            // Confirm tx_done returns LOW
            @(posedge clk);
            #1;

            if (tx_done !== 1'b0) begin
                $display("FAIL: tx_done did not return LOW");
                $finish;
            end
        end
    endtask

    // Main regression sequence
    initial begin
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART TX REGRESSION TEST STARTED");
        $display("--------------------------------");

        transmit_and_check(8'h00);
        transmit_and_check(8'hFF);
        transmit_and_check(8'h55);
        transmit_and_check(8'h3C);

        $display("--------------------------------");
        $display("ALL REGRESSION TESTS PASSED");
        $display("Total bytes tested: 4");
        $display("Frame format: 8N1");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_tx_regression.vcd");
        $dumpvars(0, uart_tx_regression_tb);
    end

    // Timeout protection
    initial begin
        #10000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
