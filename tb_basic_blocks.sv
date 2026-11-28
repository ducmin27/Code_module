`timescale 1ns / 1ps

module tb_basic_blocks();
    reg         clk, reset, en, sel32, sel4;
    reg  [31:0] d_flopr, a_add, b_add, d0_32, d1_32;
    reg  [1:0]  d_flopenr;
    reg  [3:0]  d0_4, d1_4;

    wire [31:0] q_flopr, y_add, y_mux32;
    wire [1:0]  q_flopenr;
    wire [3:0]  y_mux4;

    integer errors = 0;

    // Khoi tao 4 DUT tu basic_blocks.v
    flopr   #(32) dut_flopr   (.clk(clk), .reset(reset), .d(d_flopr), .q(q_flopr));
    flopenr #(2)  dut_flopenr (.clk(clk), .reset(reset), .en(en), .d(d_flopenr), .q(q_flopenr));
    adder   #(32) dut_adder   (.a(a_add), .b(b_add), .y(y_add));
    mux2    #(32) dut_mux32   (.d0(d0_32), .d1(d1_32), .s(sel32), .y(y_mux32));
    mux2    #(4)  dut_mux4    (.d0(d0_4),  .d1(d1_4),  .s(sel4),  .y(y_mux4));

    // Xung nhip chu ky 10ns
    initial clk = 0;
    always #5 clk = ~clk;

    task check32;
        input [255:0] name;
        input [31:0]  actual, expected;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: Actual=0x%08h | Expected=0x%08h", name, actual, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: 0x%08h", name, actual);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_basic_blocks.vcd");
        $dumpvars(0, tb_basic_blocks);
        $display("=== BAT DAU KIEM THU BASIC_BLOCKS (flopr, flopenr, adder, mux2) ===");

        // 1. Kiem thu Reset bat dong bo cho flopr va flopenr
        reset = 1; en = 0;
        d_flopr = 32'h12345678; d_flopenr = 2'b11;
        a_add = 0; b_add = 0;
        d0_32 = 32'hAAAA_BBBB; d1_32 = 32'h5555_CCCC; sel32 = 0;
        d0_4  = 4'h3;          d1_4  = 4'hF;          sel4  = 0;
        #3;
        check32("flopr async reset", q_flopr, 32'h0000_0000);
        if (q_flopenr !== 2'b00) begin
            $display("[FAIL] flopenr async reset: Actual=%b | Expected=00", q_flopenr);
            errors = errors + 1;
        end else $display("[PASS] flopenr async reset: %b", q_flopenr);

        // 2. Nha Reset, kiem thu flopr nap gia tri va flopenr giu gia tri khi en=0
        reset = 0; en = 0;
        d_flopr = 32'h0000_0004; d_flopenr = 2'b10;
        @(posedge clk); #1;
        check32("flopr capture 0x04", q_flopr, 32'h0000_0004);
        if (q_flopenr !== 2'b00) begin
            $display("[FAIL] flopenr hold (en=0): Actual=%b | Expected=00", q_flopenr);
            errors = errors + 1;
        end else $display("[PASS] flopenr hold (en=0): %b", q_flopenr);

        // 3. Bat en=1 cho flopenr
        en = 1; d_flopenr = 2'b10; d_flopr = 32'h0000_0020;
        @(posedge clk); #1;
        check32("flopr capture 0x20", q_flopr, 32'h0000_0020);
        if (q_flopenr !== 2'b10) begin
            $display("[FAIL] flopenr load (en=1): Actual=%b | Expected=10", q_flopenr);
            errors = errors + 1;
        end else $display("[PASS] flopenr load (en=1): %b", q_flopenr);

        // 4. Tat en=0, doi d_flopenr -> phai giu nguyen 2'b10
        en = 0; d_flopenr = 2'b01;
        @(posedge clk); #1;
        if (q_flopenr !== 2'b10) begin
            $display("[FAIL] flopenr retain 10: Actual=%b | Expected=10", q_flopenr);
            errors = errors + 1;
        end else $display("[PASS] flopenr retain 10: %b", q_flopenr);

        // 5. Kiem thu adder 32-bit
        a_add = 32'h0000_0018; b_add = 32'd4; #2;
        check32("adder PC+4 (0x18+4)", y_add, 32'h0000_001C);

        a_add = 32'hFFFF_FFFF; b_add = 32'd1; #2;
        check32("adder wrap-around", y_add, 32'h0000_0000);

        // 6. Kiem thu mux2 (32-bit va 4-bit)
        sel32 = 0; sel4 = 0; #2;
        check32("mux2 32-bit s=0", y_mux32, 32'hAAAA_BBBB);
        if (y_mux4 !== 4'h3) begin $display("[FAIL] mux2 4-bit s=0"); errors = errors + 1; end
        else $display("[PASS] mux2 4-bit s=0: 0x%h", y_mux4);

        sel32 = 1; sel4 = 1; #2;
        check32("mux2 32-bit s=1", y_mux32, 32'h5555_CCCC);
        if (y_mux4 !== 4'hF) begin $display("[FAIL] mux2 4-bit s=1"); errors = errors + 1; end
        else $display("[PASS] mux2 4-bit s=1: 0x%h", y_mux4);

        $display("=== KET QUA TB_BASIC_BLOCKS: %0d LOI ===", errors);
        $finish;
    end
endmodule