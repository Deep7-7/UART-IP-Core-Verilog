
`timescale 1ns/1ps

module uart_core_sv_tb;

    // ==========================================
    // 1. TESTBENCH SIGNALS
    // ==========================================

    logic clk;
    logic reset;
    logic tx_start;
    logic [7:0] tx_data;

    logic [7:0] random_data;
    integer random_index;

    // Functional coverage counters
    integer zero_count;
    integer ones_count;
    integer alternating_count;
    integer mixed_count;
    integer random_count;
    integer total_count;

    logic in_random_phase;

    // ==========================================
    // 2. DUT OUTPUT SIGNALS
    // ==========================================

    wire tx_serial;
    wire tx_busy;
    wire tx_done;

    wire [7:0] rx_data;
    wire rx_valid;
    wire rx_busy;
    wire framing_error;
    wire parity_error;

    // ==========================================
    // 3. DESIGN UNDER TEST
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
    // 4. CLOCK GENERATION
    // ==========================================

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // ==========================================
    // 5. AUTOMATIC TRANSMISSION AND CHECKING TASK
    // ==========================================

    task automatic send_and_check(input logic [7:0] expected_data);

        begin

            // Start transmission
            @(negedge clk);

            tx_data = expected_data;
            tx_start = 1'b1;

            @(negedge clk);
            tx_start = 1'b0;

            // Wait for receiver to complete
            wait (rx_valid === 1'b1);
            #1;

            // Check received data
            assert (rx_data === expected_data)
            else begin
                $fatal(1,
                    "DATA ERROR: Expected=%h Received=%h",
                    expected_data, rx_data);
            end

            // Check parity error
            assert (parity_error === 1'b0)
            else $fatal(1, "Unexpected parity error");

            // Check framing error
            assert (framing_error === 1'b0)
            else $fatal(1, "Unexpected framing error");

            // ==================================
            // FUNCTIONAL COVERAGE COLLECTION
            // ==================================

            if (expected_data == 8'h00)
                zero_count++;

            else if (expected_data == 8'hFF)
                ones_count++;

            else if (expected_data == 8'h55 ||
                     expected_data == 8'hAA)
                alternating_count++;

            else
                mixed_count++;

            // Count randomized transactions
            if (in_random_phase)
                random_count++;

            // Count all successful transactions
            total_count++;

            $display(
                "PASS: Transmitted=%h Received=%h",
                expected_data, rx_data
            );

            // Wait for transmitter to return to idle
            wait (tx_busy === 1'b0);

            @(negedge clk);

        end

    endtask

    // ==========================================
    // 6. MAIN TEST SEQUENCE
    // ==========================================

    initial begin

        // Initialize coverage counters
        zero_count = 0;
        ones_count = 0;
        alternating_count = 0;
        mixed_count = 0;
        random_count = 0;
        total_count = 0;

        in_random_phase = 0;
        random_data = 8'h00;

        // Initialize UART
        reset = 1'b1;
        tx_start = 1'b0;
        tx_data = 8'h00;

        repeat (2) @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------");
        $display("SYSTEMVERILOG UART TEST STARTED");
        $display("--------------------------------");

        // ==================================
        // DIRECTED TESTS
        // ==================================

        $display("");
        $display("STARTING DIRECTED TESTS");

        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'h3C);
        send_and_check(8'hA5);

        // ==================================
        // RANDOMIZED TESTS
        // ==================================

        $display("");
        $display("--------------------------------");
        $display("STARTING RANDOMIZED TESTS");
        $display("--------------------------------");

        in_random_phase = 1;

        for (random_index = 0;
             random_index < 20;
             random_index = random_index + 1) begin

            random_data = $urandom_range(0, 255);

            $display(
                "Random Test %0d: Data = 0x%h",
                random_index + 1, random_data
            );

            send_and_check(random_data);

        end

        in_random_phase = 0;

        // ==================================
        // 7. FUNCTIONAL COVERAGE REPORT
        // ==================================

        $display("");
        $display("--------------------------------");
        $display("FUNCTIONAL COVERAGE REPORT");
        $display("--------------------------------");

        $display("Zero patterns        : %0d", zero_count);
        $display("All-one patterns     : %0d", ones_count);
        $display("Alternating patterns : %0d", alternating_count);
        $display("Mixed patterns       : %0d", mixed_count);
        $display("Random transactions  : %0d", random_count);

        $display("Total successful transactions: %0d",
                 total_count);

        $display("--------------------------------");

        // ==================================
        // 8. COVERAGE COMPLETION CHECKS
        // ==================================

        assert (total_count == 25)
        else $fatal(1, "Incorrect total transaction count");

        assert (random_count == 20)
        else $fatal(1, "Random transaction count incorrect");

        assert (zero_count > 0 &&
                ones_count > 0 &&
                alternating_count > 0 &&
                mixed_count > 0)
        else $fatal(1, "One or more data-pattern categories were not tested");

        $display("PASS: All data-pattern categories exercised");
        $display("PASS: All 20 randomized transactions completed");

        $display("--------------------------------");
        $display("ALL SYSTEMVERILOG TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

    // ==========================================
    // 9. WAVEFORM GENERATION
    // ==========================================

    initial begin
        $dumpfile("sim/waves/uart_core_sv.vcd");
        $dumpvars(0, uart_core_sv_tb);
    end

    // ==========================================
    // 10. SIMULATION TIMEOUT
    // ==========================================

    initial begin

        #50000;

        $fatal(1, "SIMULATION TIMEOUT");

    end

endmodule
