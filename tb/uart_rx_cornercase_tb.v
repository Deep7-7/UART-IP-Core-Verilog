
`timescale 1ns/1ps

module uart_rx_cornercase_tb;

    reg clk;
    reg reset;
    reg rx_serial;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;

    integer rx_valid_seen;
    integer framing_error_seen;
    reg [7:0] observed_data;

    // UART Receiver
    uart_rx #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) dut (
        .clk(clk),
        .reset(reset),
        .rx_serial(rx_serial),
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

    // Capture one-cycle status pulses
    always @(posedge clk) begin
        if (rx_valid === 1'b1) begin
            rx_valid_seen = 1;
            observed_data = rx_data;
        end

        if (framing_error === 1'b1) begin
            framing_error_seen = 1;
        end
    end

    // Send a UART frame with a selectable stop bit
    task send_frame;
        input [7:0] data;
        input stop_value;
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

            // Stop bit
            rx_serial = stop_value;
            repeat (10) @(negedge clk);

            // Return serial line to idle HIGH
            rx_serial = 1'b1;
            repeat (2) @(negedge clk);
        end
    endtask

    // Main test sequence
    initial begin
        reset = 1'b1;
        rx_serial = 1'b1;

        rx_valid_seen = 0;
        framing_error_seen = 0;
        observed_data = 8'h00;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART RX CORNER-CASE TEST STARTED");
        $display("--------------------------------");

        // TEST 1: False start bit
        // A short LOW pulse must not be accepted as a valid frame.

        @(negedge clk);
        rx_serial = 1'b0;

        repeat (2) @(negedge clk);
        rx_serial = 1'b1;

        repeat (10) @(negedge clk);

        if (rx_valid_seen !== 0 ||
            framing_error_seen !== 0 ||
            rx_busy !== 1'b0) begin

            $display("FAIL: False start detection");
            $finish;
        end

        $display("PASS: False start rejected");

        // TEST 2: Invalid stop bit
        // A LOW stop bit must cause a framing error.

        rx_valid_seen = 0;
        framing_error_seen = 0;

        send_frame(8'hA5, 1'b0);

        if (framing_error_seen !== 1) begin
            $display("FAIL: Framing error was not detected");
            $finish;
        end

        if (rx_valid_seen !== 0) begin
            $display("FAIL: Invalid frame was accepted");
            $finish;
        end

        if (rx_busy !== 1'b0) begin
            $display("FAIL: RX did not return to idle");
            $finish;
        end

        $display("PASS: Invalid stop bit detected");
        $display("PASS: Invalid frame rejected");

        // TEST 3: Reset during reception

        rx_valid_seen = 0;
        framing_error_seen = 0;

        // Begin a new frame
        @(negedge clk);
        rx_serial = 1'b0;

        repeat (10) @(negedge clk);

        // Begin first data bit
        rx_serial = 1'b1;

        repeat (3) @(negedge clk);

        // Apply asynchronous reset during reception
        reset = 1'b1;
        #1;

        if (rx_busy !== 1'b0 ||
            rx_valid !== 1'b0 ||
            framing_error !== 1'b0) begin

            $display("FAIL: RX reset during reception");
            $finish;
        end

        $display("PASS: Reset interrupted reception correctly");

        // Release reset
        rx_serial = 1'b1;
        repeat (2) @(negedge clk);
        reset = 1'b0;

        repeat (2) @(negedge clk);

        // TEST 4: Recovery after reset
        rx_valid_seen = 0;
        framing_error_seen = 0;
        observed_data = 8'h00;

        send_frame(8'hC3, 1'b1);

        if (rx_valid_seen !== 1 ||
            observed_data !== 8'hC3) begin

            $display("FAIL: RX recovery after reset");
            $finish;
        end

        if (framing_error_seen !== 0) begin
            $display("FAIL: Unexpected framing error after reset");
            $finish;
        end

        if (rx_busy !== 1'b0) begin
            $display("FAIL: RX did not return to idle after recovery");
            $finish;
        end

        $display("PASS: Valid byte 0xC3 received after reset");

        $display("--------------------------------");
        $display("ALL RX CORNER-CASE TESTS PASSED");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_rx_cornercase.vcd");
        $dumpvars(0, uart_rx_cornercase_tb);
    end

    // Simulation timeout
    initial begin
        #20000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
