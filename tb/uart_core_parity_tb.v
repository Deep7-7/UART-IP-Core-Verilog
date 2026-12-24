
`timescale 1ns/1ps

module uart_core_parity_tb;

    reg clk;
    reg reset;
    reg tx_start;
    reg [7:0] tx_data;

    wire serial_8n1;
    wire serial_8e1;
    wire serial_8o1;

    wire [7:0] rx_data_8n1;
    wire [7:0] rx_data_8e1;
    wire [7:0] rx_data_8o1;

    wire rx_valid_8n1, rx_valid_8e1, rx_valid_8o1;
    wire tx_busy_8n1, tx_busy_8e1, tx_busy_8o1;
    wire rx_busy_8n1, rx_busy_8e1, rx_busy_8o1;

    wire parity_error_8n1, parity_error_8e1, parity_error_8o1;
    wire framing_error_8n1, framing_error_8e1, framing_error_8o1;

    wire tx_done_8n1, tx_done_8e1, tx_done_8o1;

    // Sticky completion flags
    reg seen_8n1;
    reg seen_8e1;
    reg seen_8o1;

    // Captured received data
    reg [7:0] captured_8n1;
    reg [7:0] captured_8e1;
    reg [7:0] captured_8o1;

    // Sticky error flags
    reg parity_seen_8n1, parity_seen_8e1, parity_seen_8o1;
    reg framing_seen_8n1, framing_seen_8e1, framing_seen_8o1;

    // 8N1 UART Core
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(0)
    ) core_8n1 (
        .clk(clk), .reset(reset),
        .tx_start(tx_start), .tx_data(tx_data),
        .tx_serial(serial_8n1),
        .tx_busy(tx_busy_8n1), .tx_done(tx_done_8n1),
        .rx_serial(serial_8n1), .rx_data(rx_data_8n1),
        .rx_valid(rx_valid_8n1), .rx_busy(rx_busy_8n1),
        .framing_error(framing_error_8n1),
        .parity_error(parity_error_8n1)
    );

    // 8E1 UART Core
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(1)
    ) core_8e1 (
        .clk(clk), .reset(reset),
        .tx_start(tx_start), .tx_data(tx_data),
        .tx_serial(serial_8e1),
        .tx_busy(tx_busy_8e1), .tx_done(tx_done_8e1),
        .rx_serial(serial_8e1), .rx_data(rx_data_8e1),
        .rx_valid(rx_valid_8e1), .rx_busy(rx_busy_8e1),
        .framing_error(framing_error_8e1),
        .parity_error(parity_error_8e1)
    );

    // 8O1 UART Core
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(2)
    ) core_8o1 (
        .clk(clk), .reset(reset),
        .tx_start(tx_start), .tx_data(tx_data),
        .tx_serial(serial_8o1),
        .tx_busy(tx_busy_8o1), .tx_done(tx_done_8o1),
        .rx_serial(serial_8o1), .rx_data(rx_data_8o1),
        .rx_valid(rx_valid_8o1), .rx_busy(rx_busy_8o1),
        .framing_error(framing_error_8o1),
        .parity_error(parity_error_8o1)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Record each receiver's completion independently
    always @(posedge clk) begin

        if (reset) begin
            seen_8n1 <= 0;
            seen_8e1 <= 0;
            seen_8o1 <= 0;

            parity_seen_8n1 <= 0;
            parity_seen_8e1 <= 0;
            parity_seen_8o1 <= 0;

            framing_seen_8n1 <= 0;
            framing_seen_8e1 <= 0;
            framing_seen_8o1 <= 0;
        end
        else begin

            if (rx_valid_8n1) begin
                seen_8n1 <= 1;
                captured_8n1 <= rx_data_8n1;
            end

            if (rx_valid_8e1) begin
                seen_8e1 <= 1;
                captured_8e1 <= rx_data_8e1;
            end

            if (rx_valid_8o1) begin
                seen_8o1 <= 1;
                captured_8o1 <= rx_data_8o1;
            end

            if (parity_error_8n1) parity_seen_8n1 <= 1;
            if (parity_error_8e1) parity_seen_8e1 <= 1;
            if (parity_error_8o1) parity_seen_8o1 <= 1;

            if (framing_error_8n1) framing_seen_8n1 <= 1;
            if (framing_error_8e1) framing_seen_8e1 <= 1;
            if (framing_error_8o1) framing_seen_8o1 <= 1;

        end
    end

    // Send and verify one byte
    task send_and_check;
        input [7:0] expected_data;

        begin

            @(negedge clk);

            // Clear previous test results
            seen_8n1 = 0;
            seen_8e1 = 0;
            seen_8o1 = 0;

            parity_seen_8n1 = 0;
            parity_seen_8e1 = 0;
            parity_seen_8o1 = 0;

            framing_seen_8n1 = 0;
            framing_seen_8e1 = 0;
            framing_seen_8o1 = 0;

            // Start all transmitters
            tx_data = expected_data;
            tx_start = 1;

            @(negedge clk);
            tx_start = 0;

            // Wait for all three receivers independently
            wait (seen_8n1 && seen_8e1 && seen_8o1);
            #1;

            // Verify received bytes
            if (captured_8n1 !== expected_data ||
                captured_8e1 !== expected_data ||
                captured_8o1 !== expected_data) begin

                $display("FAIL: Data mismatch for 0x%h", expected_data);
                $display("8N1 received: 0x%h", captured_8n1);
                $display("8E1 received: 0x%h", captured_8e1);
                $display("8O1 received: 0x%h", captured_8o1);
                $finish;
            end

            // Verify no parity or framing errors
            if (parity_seen_8n1 || parity_seen_8e1 ||
                parity_seen_8o1 || framing_seen_8n1 ||
                framing_seen_8e1 || framing_seen_8o1) begin

                $display("FAIL: Unexpected parity or framing error");
                $finish;
            end

            $display("PASS: 0x%h | 8N1 OK | 8E1 OK | 8O1 OK",
                     expected_data);

            // Wait until all transmitters finish
            wait (tx_busy_8n1 === 0 &&
                  tx_busy_8e1 === 0 &&
                  tx_busy_8o1 === 0);

            @(negedge clk);

        end
    endtask

    // Main test
    initial begin

        reset = 1;
        tx_start = 0;
        tx_data = 0;

        captured_8n1 = 0;
        captured_8e1 = 0;
        captured_8o1 = 0;

        repeat (2) @(negedge clk);
        reset = 0;

        $display("--------------------------------");
        $display("UART CORE PARITY TEST STARTED");
        $display("--------------------------------");

        send_and_check(8'h00);
        send_and_check(8'h01);
        send_and_check(8'h55);
        send_and_check(8'hA5);
        send_and_check(8'hFF);

        $display("--------------------------------");
        $display("ALL UART CORE PARITY TESTS PASSED");
        $display("8N1: PASS");
        $display("8E1: PASS");
        $display("8O1: PASS");
        $display("Total test bytes: 5 per configuration");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_core_parity.vcd");
        $dumpvars(0, uart_core_parity_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
