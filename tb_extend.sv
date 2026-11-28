`timescale 1ns / 1ps

module tb_extend();
    reg  [23:0] instr;
    reg  [1:0]  immsrc;
    wire [31:0] extimm;

    integer errors = 0;

    extend dut (.instr(instr), .immsrc(immsrc), .extimm(extimm));

    task check_ext;
        input [255:0] name;
        input [23:0]  in_instr;
        input [1:0]   in_src;
        input [31:0]  expected;
        begin
            instr  = in_instr;
            immsrc = in_src;
            #5;
            if (extimm !== expected) begin
                $display("[FAIL] %0s: immsrc=%b instr=0x%06h -> Actual=0x%08h | Expected=0x%08h",
                         name, in_src, in_instr, extimm, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: immsrc=%b instr=0x%06h -> 0x%08h",
                         name, in_src, in_instr, extimm);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_extend.vcd");
        $dumpvars(0, tb_extend);
        $display("=== BAT DAU KIEM THU EXTEND ===");

        // 00: Zero-extend 8-bit (Data Processing / MOV)
        check_ext("DP Imm8 = 0x05",       24'hA00005, 2'b00, 32'h0000_0005);
        check_ext("DP Imm8 = 0xFF (MSB=1)", 24'h1234FF, 2'b00, 32'h0000_00FF);

        // 01: Zero-extend 12-bit (LDR / STR)
        check_ext("Mem Offset = 96 (0x60)", 24'h803060, 2'b01, 32'h0000_0060);
        check_ext("Mem Offset max 0xFFF",   24'h555FFF, 2'b01, 32'h0000_0FFF);

        // 10: Sign-extend 24-bit << 2 (Branch)
        check_ext("Branch offset = 0",      24'h000000, 2'b10, 32'h0000_0000);
        check_ext("Branch forward (+5)",    24'h000005, 2'b10, 32'h0000_0014); // +20 bytes
        check_ext("Branch backward (-2)",   24'hFFFFFE, 2'b10, 32'hFFFF_FFF8); // -8 bytes
        check_ext("Branch backward (-1)",   24'hFFFFFF, 2'b10, 32'hFFFF_FFFC); // -4 bytes

        $display("=== KET QUA TB_EXTEND: %0d LOI ===", errors);
        $finish;
    end
endmodule