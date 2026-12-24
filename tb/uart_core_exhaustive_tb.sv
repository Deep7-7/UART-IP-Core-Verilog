
`timescale 1ns/1ps

module uart_core_exhaustive_tb;

    // ==========================================
    // 1. TESTBENCH SIGNALS
    // ==========================================

    logic clk;
    logic reset;
    logic tx_start;
    logic [7:0] tx_data;

    // DUT outputs
    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;
    wire parity_error;

    // Exhaustive test variables
    integer byte_value;
    integer passed_count;

    // Track every possible received byte
    logic [255:0] seen_values;

    // ==========================================
    // 2. UART CORE (DESIGN UNDER TEST)
    // ==========================================

    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(0)
    ) dut (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy),
        .tx_done(tx_done),

        .rx_serial(tx_serial),
        .rx_data(rx_data),
        .rx_valid(rx_valid),
        .rx_busy(rx_busy),
        .framing_error(framing_error),
        .parity_error(parity_error)
    );

    // ==========================================
    // 3. CLOCK GENERATION
    // ==========================================

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ==========================================
    // 4. AUTOMATIC SELF-CHECKING TASK
    // ==========================================

    task automatic send_and_check(
        input logic [7:0] expected_data
    );

        begin

            // Start transmission
            @(negedge clk);

            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for complete reception
            wait (rx_valid === 1'b1);
            #1;

            // Check received data
            assert (rx_data === expected_data)
            else begin
                $fatal(1,
                    "DATA ERROR: Expected=%h Received=%h",
                    expected_data, rx_data);
            end

            // Check error flags
            assert (parity_error === 1'b0)
            else $fatal(1,
                "Unexpected parity error for 0x%h",
                expected_data);

            assert (framing_error === 1'b0)
            else $fatal(1,
                "Unexpected framing error for 0x%h",
                expected_data);

            // Record successfully verified byte
            seen_values[expected_data] = 1'b1;

            passed_count = passed_count + 1;

            // Wait until transmitter becomes idle
            wait (tx_busy === 1'b0);

            @(negedge clk);

        end

    endtask

    // ==========================================
    // 5. MAIN EXHAUSTIVE TEST SEQUENCE
    // ==========================================

    initial begin

        // Initialize signals
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        // Initialize test counters
        passed_count = 0;
        seen_values = '0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("----------------------------------------");
        $display("UART EXHAUSTIVE VERIFICATION STARTED");
        $display("Configuration: 8N1");
        $display("----------------------------------------");

        // ==================================
        // TEST ALL 256 POSSIBLE BYTE VALUES
        // ==================================

        for (byte_value = 0;
             byte_value < 256;
             byte_value = byte_value + 1) begin

            send_and_check(byte_value[7:0]);

            // Print progress after every 32 bytes
            if (((byte_value + 1) % 32) == 0) begin

                $display(
                    "PROGRESS: %0d / 256 bytes passed",
                    byte_value + 1
                );

            end

        end

        // ==================================
        // 6. FINAL VERIFICATION REPORT
        // ==================================

        $display("----------------------------------------");
        $display("EXHAUSTIVE VERIFICATION REPORT");
        $display("----------------------------------------");

        $display("Total transmitted bytes : 256");
        $display("Successful receptions   : %0d", passed_count);
        $display("Expected test cases     : 256");

        // Verify transaction count
        assert (passed_count == 256)
        else $fatal(1,
            "FAIL: Not all 256 transactions passed");

        // Verify every byte value was covered
        assert (seen_values === {256{1'b1}})
        else $fatal(1,
            "FAIL: Some byte values were not covered");

        $display("Unique byte values covered: 256 / 256");
        $display("All data comparisons: PASS");
        $display("Parity and framing checks: PASS");

        $display("----------------------------------------");
        $display("ALL EXHAUSTIVE TESTS PASSED");
        $display("----------------------------------------");

        $finish;

    end

    // ==========================================
    // 7. WAVEFORM GENERATION
    // ==========================================

    initial begin

        $dumpfile("sim/waves/uart_core_exhaustive.vcd");
        $dumpvars(0, uart_core_exhaustive_tb);

    end

    // ==========================================
    // 8. SIMULATION TIMEOUT
    // ==========================================

    initial begin

        #1000000;

        $fatal(1, "EXHAUSTIVE SIMULATION TIMEOUT");

    end

endmodule
