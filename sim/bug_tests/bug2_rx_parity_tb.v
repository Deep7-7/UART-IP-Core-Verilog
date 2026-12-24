
`timescale 1ns/1ps

module uart_rx_parity_tb;

    reg clk;
    reg reset;
    reg rx_serial;

    wire [7:0] even_rx_data;
    wire [7:0] odd_rx_data;

    wire even_rx_valid;
    wire odd_rx_valid;

    wire even_busy;
    wire odd_busy;

    wire even_framing_error;
    wire odd_framing_error;

    wire even_parity_error;
    wire odd_parity_error;

    reg even_valid_seen;
    reg odd_valid_seen;

    reg even_parity_error_seen;
    reg odd_parity_error_seen;

    reg even_framing_error_seen;
    reg odd_framing_error_seen;

    reg [7:0] even_captured_data;
    reg [7:0] odd_captured_data;

    integer i;

    // Even parity receiver: 8E1
    uart_rx #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(1)
    ) rx_even (
        .clk(clk),
        .reset(reset),
        .rx_serial(rx_serial),
        .rx_data(even_rx_data),
        .rx_valid(even_rx_valid),
        .rx_busy(even_busy),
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
        .rx_serial(rx_serial),
        .rx_data(odd_rx_data),
        .rx_valid(odd_rx_valid),
        .rx_busy(odd_busy),
        .framing_error(odd_framing_error),
        .parity_error(odd_parity_error)
    );

    // Clock: 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Capture one-cycle receiver status signals
    always @(posedge clk) begin

        if (even_rx_valid === 1'b1) begin
            even_valid_seen <= 1'b1;
            even_captured_data <= even_rx_data;
        end

        if (odd_rx_valid === 1'b1) begin
            odd_valid_seen <= 1'b1;
            odd_captured_data <= odd_rx_data;
        end

        if (even_parity_error === 1'b1)
            even_parity_error_seen <= 1'b1;

        if (odd_parity_error === 1'b1)
            odd_parity_error_seen <= 1'b1;

        if (even_framing_error === 1'b1)
            even_framing_error_seen <= 1'b1;

        if (odd_framing_error === 1'b1)
            odd_framing_error_seen <= 1'b1;
    end

    // Send one UART frame with a selected parity bit
    task send_and_check;
        input [7:0] data;
        input parity_bit;
        input expected_even_error;
        input expected_odd_error;

        integer bit_no;

        begin

            // Clear previous test results
            even_valid_seen = 0;
            odd_valid_seen = 0;

            even_parity_error_seen = 0;
            odd_parity_error_seen = 0;

            even_framing_error_seen = 0;
            odd_framing_error_seen = 0;

            // Start bit
            @(negedge clk);
            rx_serial = 1'b0;
            repeat (10) @(negedge clk);

            // Eight data bits, LSB first
            for (bit_no = 0; bit_no < 8; bit_no = bit_no + 1) begin
                rx_serial = data[bit_no];
                repeat (10) @(negedge clk);
            end

            // Parity bit
            rx_serial = parity_bit;
            repeat (10) @(negedge clk);

            // Stop bit
            rx_serial = 1'b1;
            repeat (10) @(negedge clk);

            // Wait until both receivers report a complete frame
            wait (even_valid_seen && odd_valid_seen);
            #1;

            // Check reconstructed data
            if (even_captured_data !== data ||
                odd_captured_data !== data) begin

                $display("FAIL: Received data mismatch");
                $finish;
            end

            // Check even parity result
            if (even_parity_error_seen !== expected_even_error) begin
                $display("FAIL: Even parity result for 0x%h", data);
                $finish;
            end

            // Check odd parity result
            if (odd_parity_error_seen !== expected_odd_error) begin
                $display("FAIL: Odd parity result for 0x%h", data);
                $finish;
            end

            // Check framing status
            if (even_framing_error_seen !== 1'b0 ||
                odd_framing_error_seen !== 1'b0) begin

                $display("FAIL: Unexpected framing error");
                $finish;
            end

            if (even_busy !== 1'b0 || odd_busy !== 1'b0) begin
                $display("FAIL: Receiver did not return to idle");
                $finish;
            end

            $display("PASS: Data=0x%h | Even error=%b | Odd error=%b",
                     data,
                     even_parity_error_seen,
                     odd_parity_error_seen);

        end
    endtask

    // Main test sequence
    initial begin

        reset = 1'b1;
        rx_serial = 1'b1;

        even_valid_seen = 0;
        odd_valid_seen = 0;

        even_parity_error_seen = 0;
        odd_parity_error_seen = 0;

        even_framing_error_seen = 0;
        odd_framing_error_seen = 0;

        even_captured_data = 0;
        odd_captured_data = 0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART RX PARITY TEST STARTED");
        $display("--------------------------------");

        // Correct even parity for 0xA5
        send_and_check(8'hA5, 1'b0, 1'b0, 1'b1);

        // Incorrect even parity for the even receiver
        send_and_check(8'hA5, 1'b1, 1'b1, 1'b0);

        // Correct odd parity for 0x01
        send_and_check(8'h01, 1'b0, 1'b1, 1'b0);

        // Incorrect odd parity for the odd receiver
        send_and_check(8'h01, 1'b1, 1'b0, 1'b1);

        $display("--------------------------------");
        $display("ALL RX PARITY TESTS PASSED");
        $display("Even parity checking: PASS");
        $display("Odd parity checking: PASS");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/bug2_rx_parity.vcd");
        $dumpvars(0, uart_rx_parity_tb);
    end

    // Timeout protection
    initial begin
        #15000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
