`timescale 1ns/1ps

module baud_generator_tb;

    reg clk;
    reg reset;
    wire baud_tick;

    integer cycle_count;
    integer pulse_count;

    // Connect our baud generator hardware
    baud_generator #(
        .CLOCK_FREQ(100),
        .BAUD_RATE(10)
    ) dut (
        .clk(clk),
        .reset(reset),
        .baud_tick(baud_tick)
    );

    // Generate clock with 10 ns period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Apply reset and automatically check the output
    initial begin
        reset = 1;
        cycle_count = 0;
        pulse_count = 0;

        #20;
        reset = 0;

        // Check 30 clock cycles
        repeat (30) begin

            @(posedge clk);
            #1;

            cycle_count = cycle_count + 1;

            // A baud pulse is expected every 10 cycles
            if ((cycle_count % 10) == 0) begin

                if (baud_tick !== 1'b1) begin
                    $display("FAIL: Expected baud pulse at cycle %0d",
                             cycle_count);
                    $finish;
                end
                else begin
                    pulse_count = pulse_count + 1;

                    $display("PASS: Baud pulse detected at cycle %0d",
                             cycle_count);
                end

            end
            else begin

                if (baud_tick !== 1'b0) begin
                    $display("FAIL: Unexpected baud pulse at cycle %0d",
                             cycle_count);
                    $finish;
                end

            end
        end

        if (pulse_count == 3) begin
            $display("TEST PASSED: %0d clock cycles checked.",
                     cycle_count);
            $display("Total baud pulses detected: %0d", pulse_count);
        end
        else begin
            $display("TEST FAILED");
        end

        $finish;
    end

    // Save waveform
    initial begin
        $dumpfile("sim/waves/baud_generator.vcd");
        $dumpvars(0, baud_generator_tb);
    end

    // Display signal changes
    initial begin
        $monitor("Time=%0t | Reset=%b | Baud Tick=%b",
                 $time, reset, baud_tick);
    end

endmodule