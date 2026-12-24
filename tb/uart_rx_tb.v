
`timescale 1ns/1ps

module uart_rx_tb;

    reg clk;
    reg reset;
    reg rx_serial;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;

    integer i;

    // UART Receiver with simulation parameters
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

    // Send one complete UART byte
    task send_byte;
        input [7:0] data;
        integer bit_no;

        begin
            // Start bit
            @(negedge clk);
            rx_serial = 1'b0;
            repeat (10) @(negedge clk);

            // Send 8 data bits, LSB first
            for (bit_no = 0; bit_no < 8; bit_no = bit_no + 1) begin
                rx_serial = data[bit_no];
                repeat (10) @(negedge clk);
            end

            // Stop bit: hold HIGH for one complete bit period
            rx_serial = 1'b1;
            repeat (10) @(negedge clk);
        end
    endtask

    // Check received data
    task check_received_byte;
        input [7:0] expected_data;

        begin
            wait (rx_valid === 1'b1);
            #1;

            if (rx_data !== expected_data) begin
                $display("FAIL: Expected 0x%h, received 0x%h",
                         expected_data, rx_data);
                $finish;
            end

            if (framing_error !== 1'b0) begin
                $display("FAIL: Unexpected framing error");
                $finish;
            end

            $display("PASS: Received byte 0x%h correctly", rx_data);

            // Check that rx_valid returns LOW
            @(posedge clk);
            #1;

            if (rx_valid !== 1'b0) begin
                $display("FAIL: rx_valid did not return LOW");
                $finish;
            end
        end
    endtask

    // Main test sequence
    initial begin
        reset = 1'b1;
        rx_serial = 1'b1;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("UART RX TEST STARTED");
        $display("--------------------------------");

        // Test four different data patterns
        fork
            begin
                send_byte(8'h00);
                send_byte(8'hFF);
                send_byte(8'h55);
                send_byte(8'h3C);
            end

            begin
                check_received_byte(8'h00);
                check_received_byte(8'hFF);
                check_received_byte(8'h55);
                check_received_byte(8'h3C);
            end
        join

        $display("--------------------------------");
        $display("ALL UART RX TESTS PASSED");
        $display("Total bytes tested: 4");
        $display("--------------------------------");

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/uart_rx.vcd");
        $dumpvars(0, uart_rx_tb);
    end

    // Timeout protection
    initial begin
        #10000;
        $display("FAIL: Simulation timeout");
        $finish;
    end

endmodule
