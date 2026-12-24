
`timescale 1ns/1ps

module uart_tx_parity_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;
    reg baud_tick;

    wire tx_even_serial;
    wire tx_odd_serial;
    wire tx_even_busy;
    wire tx_odd_busy;
    wire tx_even_done;
    wire tx_odd_done;

    integer i;

    // Even parity transmitter (8E1)
    uart_tx #(
        .PARITY_MODE(1)
    ) tx_even (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_even_serial),
        .tx_busy(tx_even_busy),
        .tx_done(tx_even_done)
    );

    // Odd parity transmitter (8O1)
    uart_tx #(
        .PARITY_MODE(2)
    ) tx_odd (
        .clk(clk),
        .reset(reset),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .baud_tick(baud_tick),
        .tx_serial(tx_odd_serial),
        .tx_busy(tx_odd_busy),
        .tx_done(tx_odd_done)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Generate one baud tick
    task pulse_baud_tick;
        begin
            @(negedge clk);
            baud_tick = 1'b1;

            @(negedge clk);
            baud_tick = 1'b0;

            #1;
        end
    endtask

    // Transmit and verify one byte in both parity modes
    task send_and_check;
        input [7:0] expected_data;

        integer bit_no;
        reg expected_even_parity;
        reg expected_odd_parity;

        begin
            expected_even_parity = ^expected_data;
            expected_odd_parity  = ~^expected_data;

            // Start transmission
            @(negedge clk);
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            #1;

            if (tx_even_busy !== 1'b1 ||
                tx_odd_busy !== 1'b1) begin
                $display("FAIL: TX did not become busy");
                $finish;
            end

            // Check start bit
            pulse_baud_tick;

            if (tx_even_serial !== 1'b0 ||
                tx_odd_serial !== 1'b0) begin
                $display("FAIL: Start bit");
                $finish;
            end

            // Check 8 data bits, LSB first
            for (bit_no = 0; bit_no < 8;
                 bit_no = bit_no + 1) begin

                pulse_baud_tick;

                if (tx_even_serial !== expected_data[bit_no] ||
                    tx_odd_serial !== expected_data[bit_no]) begin
                    $display("FAIL: Data bit %0d", bit_no);
                    $finish;
                end
            end

            // Check even and odd parity bits
            pulse_baud_tick;

            if (tx_even_serial !== expected_even_parity) begin
                $display("FAIL: Even parity for 0x%h", expected_data);
                $finish;
            end

            if (tx_odd_serial !== expected_odd_parity) begin
                $display("FAIL: Odd parity for 0x%h", expected_data);
                $finish;
            end

            // Check stop bit
            pulse_baud_tick;

            if (tx_even_serial !== 1'b1 ||
                tx_odd_serial !== 1'b1) begin
                $display("FAIL: Stop bit");
                $finish;
            end

            // Check transmission completion
            pulse_baud_tick;

            if (tx_even_done !== 1'b1 ||
                tx_odd_done !== 1'b1 ||
                tx_even_busy !== 1'b0 ||
                tx_odd_busy !== 1'b0) begin
                $display("FAIL: Transmission completion");
                $finish;
            end

            $display("PASS: 0x%h | Even parity=%b | Odd parity=%b",
                     expected_data,
                     expected_even_parity,
                     expected_odd_parity);

            @(posedge clk);
            #1;

            if (tx_even_done !== 1'b0 ||
                tx_odd_done !== 1'b0) begin
                $display("FAIL: tx_done did not return LOW");
                $finish;
            end
        end
    endtask

    // Main test sequence
    initial begin
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;
        baud_tick = 1'b0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART TX PARITY TEST STARTED");
        $display("--------------------------------");

        send_and_check(8'h00);
        send_and_check(8'h01);
        send_and_check(8'hA5);
        send_and_check(8'hFF);

        $display("--------------------------------");
        $display("ALL TX PARITY TESTS PASSED");
        $display("Even parity: 8E1");
        $display("Odd parity: 8O1");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_tx_parity.vcd");
        $dumpvars(0, uart_tx_parity_tb);
    end

    // Timeout protection
    initial begin
        #10000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
