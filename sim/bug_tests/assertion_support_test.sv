module assertion_support_test;

    initial begin
        $display("Testing Icarus SystemVerilog assertions...");

        assert (1'b0)
        else $fatal(1, "EXPECTED RESULT: Immediate assertion executed");

        $display("ERROR: Assertion did not trigger.");
        $finish;
    end

endmodule