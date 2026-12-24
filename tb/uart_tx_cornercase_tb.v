
`timescale 1ns/1ps

module uart_tx_cornercase_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire baud_tick;
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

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

    // Wait until TX consumes a baud tick
    task wait_for_tx_tick;
        begin
            @(posedge baud_tick);
            @(posedge clk);
            #1;
        end
    endtask

    // Start transmission
    task start_transmission;
        input [7:0] data;
        begin
            @(negedge clk);
            tx_data = data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            #1;

            if (tx_busy !== 1'b1) begin
                $display("FAIL: TX did not become busy");
                $finish;
            end
        end
    endtask

    // Verify a complete UART frame
    task verify_frame;
        input [7:0] expected_data;

        reg [7:0] captured_data;
        integer bit_number;

        begin
            // Start bit
            wait_for_tx_tick();

            if (tx_serial !== 1'b0) begin
                $display("FAIL: Start bit");
                $finish;
            end

            // Eight data bits, LSB first
            for (bit_number = 0; bit_number < 8;
                 bit_number = bit_number + 1) begin

                wait_for_tx_tick();
                captured_data[bit_number] = tx_serial;

                if (tx_serial !== expected_data[bit_number]) begin
                    $display("FAIL: Data bit %0d", bit_number);
                    $finish;
                end
            end

            // Stop bit
            wait_for_tx_tick();

            if (tx_serial !== 1'b1) begin
                $display("FAIL: Stop bit");
                $finish;
            end

            // Completion
            wait_for_tx_tick();

            if (tx_done !== 1'b1 || tx_busy !== 1'b0) begin
                $display("FAIL: Transmission completion");
                $finish;
            end

            if (captured_data !== expected_data) begin
                $display("FAIL: Data mismatch");
                $finish;
            end
        end
    endtask

    // Main corner-case tests
    initial begin

        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART TX CORNER-CASE TEST STARTED");
        $display("--------------------------------");

        // TEST 1: Request a second transmission while TX is busy
        start_transmission(8'hA5);

        // Consume start bit
        wait_for_tx_tick();

        if (tx_serial !== 1'b0) begin
            $display("FAIL: Initial start bit");
            $finish;
        end

        // Check data bits
        begin : BUSY_TEST
            reg [7:0] captured_data;
            integer b;

            for (b = 0; b < 8; b = b + 1) begin
                wait_for_tx_tick();
                captured_data[b] = tx_serial;

                // Send another request while the transmitter is busy
                if (b == 2) begin
                    @(negedge clk);
                    tx_data = 8'h3C;
                    tx_start = 1'b1;

                    @(negedge clk);
                    tx_start = 1'b0;

                    #1;

                    if (tx_busy !== 1'b1) begin
                        $display("FAIL: TX stopped during busy request");
                        $finish;
                    end

                    $display("PASS: Busy request did not interrupt TX");
                end
            end

            if (captured_data !== 8'hA5) begin
                $display("FAIL: Original data was corrupted");
                $finish;
            end
        end

        // Finish original frame
        wait_for_tx_tick();

        if (tx_serial !== 1'b1) begin
            $display("FAIL: Stop bit after busy request");
            $finish;
        end

        wait_for_tx_tick();

        if (tx_done !== 1'b1 || tx_busy !== 1'b0) begin
            $display("FAIL: Completion after busy request");
            $finish;
        end

        $display("PASS: Original byte 0xA5 transmitted correctly");

        // Confirm the ignored request was not queued
        repeat (3) @(posedge clk);
        #1;

        if (tx_busy !== 1'b0 || tx_serial !== 1'b1) begin
            $display("FAIL: Unexpected second transmission");
            $finish;
        end

        $display("PASS: Busy request was not queued");

        // TEST 2: Reset during an active transmission
        start_transmission(8'h96);

        // Enter the data portion of the frame
        wait_for_tx_tick();
        wait_for_tx_tick();

        // Apply asynchronous reset during transmission
        reset = 1'b1;
        #1;

        if (tx_busy !== 1'b0 ||
            tx_serial !== 1'b1 ||
            tx_done !== 1'b0) begin

            $display("FAIL: TX did not reset correctly");
            $finish;
        end

        $display("PASS: Reset interrupted transmission correctly");

        // Hold reset and release it
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // TEST 3: Verify recovery after reset
        start_transmission(8'hC3);
        verify_frame(8'hC3);

        $display("PASS: TX recovered after reset");
        $display("--------------------------------");
        $display("ALL CORNER-CASE TESTS PASSED");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_tx_cornercase.vcd");
        $dumpvars(0, uart_tx_cornercase_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
