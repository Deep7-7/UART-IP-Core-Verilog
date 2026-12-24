
`timescale 1ns/1ps

module uart_core_error_tb;

    reg clk;
    reg reset;
    reg rx_serial;

    // Even parity receiver outputs
    wire [7:0] even_rx_data;
    wire even_rx_valid;
    wire even_rx_busy;
    wire even_parity_error;
    wire even_framing_error;

    // Odd parity receiver outputs
    wire [7:0] odd_rx_data;
    wire odd_rx_valid;
    wire odd_rx_busy;
    wire odd_parity_error;
    wire odd_framing_error;

    // Unused transmitter outputs
    wire even_tx_serial, odd_tx_serial;
    wire even_tx_busy, odd_tx_busy;
    wire even_tx_done, odd_tx_done;

    reg even_valid_seen;
    reg odd_valid_seen;

    reg even_parity_seen;
    reg odd_parity_seen;

    reg even_framing_seen;
    reg odd_framing_seen;

    reg [7:0] captured_even;
    reg [7:0] captured_odd;

    // Even parity UART Core
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(1)
    ) core_even (
        .clk(clk),
        .reset(reset),

        .tx_start(1'b0),
        .tx_data(8'h00),
        .tx_serial(even_tx_serial),
        .tx_busy(even_tx_busy),
        .tx_done(even_tx_done),

        .rx_serial(rx_serial),
        .rx_data(even_rx_data),
        .rx_valid(even_rx_valid),
        .rx_busy(even_rx_busy),
        .framing_error(even_framing_error),
        .parity_error(even_parity_error)
    );

    // Odd parity UART Core
    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(2)
    ) core_odd (
        .clk(clk),
        .reset(reset),

        .tx_start(1'b0),
        .tx_data(8'h00),
        .tx_serial(odd_tx_serial),
        .tx_busy(odd_tx_busy),
        .tx_done(odd_tx_done),

        .rx_serial(rx_serial),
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

    // Capture one-cycle error and completion signals
    always @(posedge clk) begin

        if (reset) begin
            even_valid_seen <= 0;
            odd_valid_seen <= 0;

            even_parity_seen <= 0;
            odd_parity_seen <= 0;

            even_framing_seen <= 0;
            odd_framing_seen <= 0;
        end
        else begin

            if (even_rx_valid) begin
                even_valid_seen <= 1;
                captured_even <= even_rx_data;
            end

            if (odd_rx_valid) begin
                odd_valid_seen <= 1;
                captured_odd <= odd_rx_data;
            end

            if (even_parity_error)
                even_parity_seen <= 1;

            if (odd_parity_error)
                odd_parity_seen <= 1;

            if (even_framing_error)
                even_framing_seen <= 1;

            if (odd_framing_error)
                odd_framing_seen <= 1;

        end
    end

    // Send a UART frame with selectable parity and stop bits
    task send_frame;
        input [7:0] data;
        input parity_bit;
        input stop_bit;

        integer bit_no;

        begin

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
            rx_serial = stop_bit;
            repeat (10) @(negedge clk);

            // Return to idle HIGH
            rx_serial = 1'b1;
            repeat (4) @(negedge clk);

        end
    endtask

    // Clear captured results before each test
    task clear_results;
        begin
            even_valid_seen = 0;
            odd_valid_seen = 0;

            even_parity_seen = 0;
            odd_parity_seen = 0;

            even_framing_seen = 0;
            odd_framing_seen = 0;
        end
    endtask

    // Main test sequence
    initial begin

        reset = 1'b1;
        rx_serial = 1'b1;

        captured_even = 0;
        captured_odd = 0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART CORE ERROR TEST STARTED");
        $display("--------------------------------");

        // TEST 1: Incorrect even parity
        // 0xA5 has four 1s. Correct even parity is 0.
        // Sending 1 must trigger an error in the even receiver.

        clear_results();

        send_frame(8'hA5, 1'b1, 1'b1);

        wait (even_valid_seen && odd_valid_seen);
        #1;

        if (even_parity_seen !== 1'b1 ||
            odd_parity_seen !== 1'b0) begin
            $display("FAIL: Even parity error detection");
            $finish;
        end

        if (captured_even !== 8'hA5 ||
            captured_odd !== 8'hA5) begin
            $display("FAIL: Received data mismatch");
            $finish;
        end

        $display("PASS: Incorrect even parity detected");

        // TEST 2: Incorrect odd parity
        // Correct odd parity for 0xA5 is 1.
        // Sending 0 must trigger an error in the odd receiver.

        clear_results();

        send_frame(8'hA5, 1'b0, 1'b1);

        wait (even_valid_seen && odd_valid_seen);
        #1;

        if (even_parity_seen !== 1'b0 ||
            odd_parity_seen !== 1'b1) begin
            $display("FAIL: Odd parity error detection");
            $finish;
        end

        $display("PASS: Incorrect odd parity detected");

        // TEST 3: Invalid stop bit
        // Both receivers must report a framing error.

        clear_results();

        send_frame(8'hA5, 1'b0, 1'b0);

        wait (even_framing_seen && odd_framing_seen);
        #1;

        if (even_valid_seen !== 1'b0 ||
            odd_valid_seen !== 1'b0) begin
            $display("FAIL: Invalid frame was accepted");
            $finish;
        end

        if (even_framing_seen !== 1'b1 ||
            odd_framing_seen !== 1'b1) begin
            $display("FAIL: Framing error not detected");
            $finish;
        end

        $display("PASS: Invalid stop bit detected");
        $display("PASS: Invalid frame rejected");

        // TEST 4: Recovery after errors
        // 0xC3 has four 1s. Correct even parity is 0.

        clear_results();

        send_frame(8'hC3, 1'b0, 1'b1);

        wait (even_valid_seen && odd_valid_seen);
        #1;

        if (captured_even !== 8'hC3 ||
            captured_odd !== 8'hC3) begin
            $display("FAIL: Recovery data mismatch");
            $finish;
        end

        if (even_parity_seen !== 1'b0 ||
            odd_parity_seen !== 1'b1 ||
            even_framing_seen !== 1'b0 ||
            odd_framing_seen !== 1'b0) begin
            $display("FAIL: Recovery status incorrect");
            $finish;
        end

        $display("PASS: Receiver recovered after errors");
        $display("PASS: Valid byte 0xC3 received");

        $display("--------------------------------");
        $display("ALL UART CORE ERROR TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

    // Waveform output
    initial begin
        $dumpfile("sim/waves/uart_core_error.vcd");
        $dumpvars(0, uart_core_error_tb);
    end

    // Timeout protection
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
