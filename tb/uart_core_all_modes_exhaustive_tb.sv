
`timescale 1ns/1ps

module uart_core_all_modes_exhaustive_tb;

    // ==========================================
    // 1. COMMON TESTBENCH INPUTS
    // ==========================================

    logic clk;
    logic reset;
    logic tx_start;
    logic [7:0] tx_data;

    integer byte_value;

    // ==========================================
    // 2. UART SERIAL CONNECTIONS
    // ==========================================

    wire serial_8n1;
    wire serial_8e1;
    wire serial_8o1;

    // ==========================================
    // 3. RECEIVER DATA OUTPUTS
    // ==========================================

    wire [7:0] rx_data_8n1;
    wire [7:0] rx_data_8e1;
    wire [7:0] rx_data_8o1;

    wire rx_valid_8n1;
    wire rx_valid_8e1;
    wire rx_valid_8o1;

    wire rx_busy_8n1;
    wire rx_busy_8e1;
    wire rx_busy_8o1;

    wire tx_busy_8n1;
    wire tx_busy_8e1;
    wire tx_busy_8o1;

    wire tx_done_8n1;
    wire tx_done_8e1;
    wire tx_done_8o1;

    wire parity_error_8n1;
    wire parity_error_8e1;
    wire parity_error_8o1;

    wire framing_error_8n1;
    wire framing_error_8e1;
    wire framing_error_8o1;

    // ==========================================
    // 4. VERIFICATION TRACKING
    // ==========================================

    reg seen_8n1;
    reg seen_8e1;
    reg seen_8o1;

    reg parity_seen_8n1;
    reg parity_seen_8e1;
    reg parity_seen_8o1;

    reg framing_seen_8n1;
    reg framing_seen_8e1;
    reg framing_seen_8o1;

    reg [7:0] captured_8n1;
    reg [7:0] captured_8e1;
    reg [7:0] captured_8o1;

    // Each bit represents one successfully tested byte value
    logic [255:0] coverage_8n1;
    logic [255:0] coverage_8e1;
    logic [255:0] coverage_8o1;

    integer passed_8n1;
    integer passed_8e1;
    integer passed_8o1;

    // ==========================================
    // 5. UART CORE: 8N1
    // ==========================================

    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(0)
    ) core_8n1 (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(serial_8n1),
        .tx_busy(tx_busy_8n1),
        .tx_done(tx_done_8n1),

        .rx_serial(serial_8n1),
        .rx_data(rx_data_8n1),
        .rx_valid(rx_valid_8n1),
        .rx_busy(rx_busy_8n1),
        .framing_error(framing_error_8n1),
        .parity_error(parity_error_8n1)
    );

    // ==========================================
    // 6. UART CORE: 8E1
    // ==========================================

    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(1)
    ) core_8e1 (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(serial_8e1),
        .tx_busy(tx_busy_8e1),
        .tx_done(tx_done_8e1),

        .rx_serial(serial_8e1),
        .rx_data(rx_data_8e1),
        .rx_valid(rx_valid_8e1),
        .rx_busy(rx_busy_8e1),
        .framing_error(framing_error_8e1),
        .parity_error(parity_error_8e1)
    );

    // ==========================================
    // 7. UART CORE: 8O1
    // ==========================================

    uart_core #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10),
        .PARITY_MODE(2)
    ) core_8o1 (
        .clk(clk),
        .reset(reset),

        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(serial_8o1),
        .tx_busy(tx_busy_8o1),
        .tx_done(tx_done_8o1),

        .rx_serial(serial_8o1),
        .rx_data(rx_data_8o1),
        .rx_valid(rx_valid_8o1),
        .rx_busy(rx_busy_8o1),
        .framing_error(framing_error_8o1),
        .parity_error(parity_error_8o1)
    );

    // ==========================================
    // 8. CLOCK GENERATION
    // ==========================================

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ==========================================
    // 9. EVENT CAPTURE
    // ==========================================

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

            if (parity_error_8n1)
                parity_seen_8n1 <= 1;

            if (parity_error_8e1)
                parity_seen_8e1 <= 1;

            if (parity_error_8o1)
                parity_seen_8o1 <= 1;

            if (framing_error_8n1)
                framing_seen_8n1 <= 1;

            if (framing_error_8e1)
                framing_seen_8e1 <= 1;

            if (framing_error_8o1)
                framing_seen_8o1 <= 1;

        end

    end

    // ==========================================
    // 10. SEND AND CHECK TASK
    // ==========================================

    task automatic send_and_check(
        input logic [7:0] expected_data
    );

        begin

            // Wait for all three UARTs to become idle
            wait (
                tx_busy_8n1 === 1'b0 &&
                tx_busy_8e1 === 1'b0 &&
                tx_busy_8o1 === 1'b0 &&
                rx_busy_8n1 === 1'b0 &&
                rx_busy_8e1 === 1'b0 &&
                rx_busy_8o1 === 1'b0
            );

            @(negedge clk);

            // Clear previous transaction results
            seen_8n1 = 0;
            seen_8e1 = 0;
            seen_8o1 = 0;

            parity_seen_8n1 = 0;
            parity_seen_8e1 = 0;
            parity_seen_8o1 = 0;

            framing_seen_8n1 = 0;
            framing_seen_8e1 = 0;
            framing_seen_8o1 = 0;

            // Start all three transmitters
            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for independent receiver completion events
            wait (
                seen_8n1 &&
                seen_8e1 &&
                seen_8o1
            );

            #1;

            // Check received data in all configurations
            assert (captured_8n1 === expected_data)
            else $fatal(1,
                "8N1 DATA ERROR: Expected=%h Received=%h",
                expected_data, captured_8n1);

            assert (captured_8e1 === expected_data)
            else $fatal(1,
                "8E1 DATA ERROR: Expected=%h Received=%h",
                expected_data, captured_8e1);

            assert (captured_8o1 === expected_data)
            else $fatal(1,
                "8O1 DATA ERROR: Expected=%h Received=%h",
                expected_data, captured_8o1);

            // Check parity errors
            assert (
                !parity_seen_8n1 &&
                !parity_seen_8e1 &&
                !parity_seen_8o1
            )
            else $fatal(1,
                "Unexpected parity error for byte %h",
                expected_data);

            // Check framing errors
            assert (
                !framing_seen_8n1 &&
                !framing_seen_8e1 &&
                !framing_seen_8o1
            )
            else $fatal(1,
                "Unexpected framing error for byte %h",
                expected_data);

            // Record all three successful transactions
            coverage_8n1[expected_data] = 1'b1;
            coverage_8e1[expected_data] = 1'b1;
            coverage_8o1[expected_data] = 1'b1;

            passed_8n1++;
            passed_8e1++;
            passed_8o1++;

            // Wait until all transmitters and receivers are idle
            wait (
                tx_busy_8n1 === 1'b0 &&
                tx_busy_8e1 === 1'b0 &&
                tx_busy_8o1 === 1'b0 &&
                rx_busy_8n1 === 1'b0 &&
                rx_busy_8e1 === 1'b0 &&
                rx_busy_8o1 === 1'b0
            );

        end

    endtask

    // ==========================================
    // 11. MAIN EXHAUSTIVE TEST
    // ==========================================

    initial begin

        // Initialize inputs
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        // Initialize counters
        passed_8n1 = 0;
        passed_8e1 = 0;
        passed_8o1 = 0;

        // Initialize coverage
        coverage_8n1 = '0;
        coverage_8e1 = '0;
        coverage_8o1 = '0;

        // Initialize captured data
        captured_8n1 = 0;
        captured_8e1 = 0;
        captured_8o1 = 0;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("----------------------------------------");
        $display("ALL-MODES UART EXHAUSTIVE TEST STARTED");
        $display("----------------------------------------");

        // ==================================
        // EXHAUST ALL 256 BYTE VALUES
        // ==================================

        for (byte_value = 0;
             byte_value < 256;
             byte_value = byte_value + 1) begin

            send_and_check(byte_value[7:0]);

            // Progress every 32 byte values
            if (((byte_value + 1) % 32) == 0) begin

                $display(
                    "PROGRESS: %0d / 256 byte values verified in all modes",
                    byte_value + 1
                );

            end

        end

        // ==================================
        // 12. FINAL VERIFICATION REPORT
        // ==================================

        $display("");
        $display("----------------------------------------");
        $display("ALL-MODES EXHAUSTIVE REPORT");
        $display("----------------------------------------");

        $display("8N1 successful transfers: %0d", passed_8n1);
        $display("8E1 successful transfers: %0d", passed_8e1);
        $display("8O1 successful transfers: %0d", passed_8o1);

        $display("Total successful core transfers: %0d",
                 passed_8n1 + passed_8e1 + passed_8o1);

        // Verify all transaction counts
        assert (
            passed_8n1 == 256 &&
            passed_8e1 == 256 &&
            passed_8o1 == 256
        )
        else $fatal(1, "FAIL: Incorrect transfer count");

        // Verify every byte was covered in each configuration
        assert (coverage_8n1 === {256{1'b1}})
        else $fatal(1, "FAIL: Incomplete 8N1 byte coverage");

        assert (coverage_8e1 === {256{1'b1}})
        else $fatal(1, "FAIL: Incomplete 8E1 byte coverage");

        assert (coverage_8o1 === {256{1'b1}})
        else $fatal(1, "FAIL: Incomplete 8O1 byte coverage");

        $display("----------------------------------------");
        $display("8N1 UNIQUE BYTE COVERAGE: 256 / 256");
        $display("8E1 UNIQUE BYTE COVERAGE: 256 / 256");
        $display("8O1 UNIQUE BYTE COVERAGE: 256 / 256");
        $display("----------------------------------------");

        $display("Data integrity checks: PASS");
        $display("Parity checks: PASS");
        $display("Framing checks: PASS");

        $display("----------------------------------------");
        $display("ALL 768 CORE TRANSFERS PASSED");
        $display("----------------------------------------");

        $finish;

    end

    // ==========================================
    // 13. WAVEFORM GENERATION
    // ==========================================

    initial begin

        $dumpfile("sim/waves/uart_core_all_modes_exhaustive.vcd");
        $dumpvars(0, uart_core_all_modes_exhaustive_tb);

    end

    // ==========================================
    // 14. TIMEOUT PROTECTION
    // ==========================================

    initial begin

        #1000000;

        $fatal(1, "ALL-MODES EXHAUSTIVE SIMULATION TIMEOUT");

    end

endmodule
