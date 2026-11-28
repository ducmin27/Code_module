`timescale 1ns / 1ps

module tb_shifter();
    reg  [31:0] a;
    reg  [4:0]  shamt5;
    reg  [1:0]  sh;
    wire [31:0] y;

    integer errors = 0;

    shifter dut (.a(a), .shamt5(shamt5), .sh(sh), .y(y));

    task check_shift;
        input [255:0] name;
        input [31:0]  in_a;
        input [4:0]   in_shamt;
        input [1:0]   in_sh;
        input [31:0]  expected;
        begin
            a      = in_a;
            shamt5 = in_shamt;
            sh     = in_sh;
            #5;
            if (y !== expected) begin
                $display("[FAIL] %0s: Actual=0x%08h | Expected=0x%08h", name, y, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: 0x%08h -> 0x%08h", name, in_a, y);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_shifter.vcd");
        $dumpvars(0, tb_shifter);
        $display("=== BAT DAU KIEM THU SHIFTER ===");

        // Khong dich (shamt5 = 0)
        check_shift("No shift (shamt5=0)",    32'hA5A5_1234, 5'd0,  2'b11, 32'hA5A5_1234);

        // LSL (sh = 00)
        check_shift("LSL 5 << 2 = 20",        32'd5,         5'd2,  2'b00, 32'd20);
        check_shift("LSL 0x80000001 << 1",    32'h8000_0001, 5'd1,  2'b00, 32'h0000_0002);

        // LSR (sh = 01)
        check_shift("LSR 32 >> 1 = 16",       32'd32,        5'd1,  2'b01, 32'd16);
        check_shift("LSR MSB=1 chen bit 0",   32'h8000_0010, 5'd4,  2'b01, 32'h0800_0001);

        // ASR (sh = 10)
        check_shift("ASR so am giu bit 1",    32'h8000_0000, 5'd4,  2'b10, 32'hF800_0000);
        check_shift("ASR so duong giu bit 0", 32'h4000_0000, 5'd2,  2'b10, 32'h1000_0000);

        // ROR (sh = 11)
        check_shift("ROR xoay 4 bit",         32'h0000_000F, 5'd4,  2'b11, 32'hF000_0000);
        check_shift("ROR xoay 8 bit",         32'h1234_5678, 5'd8,  2'b11, 32'h7812_3456);

        $display("=== KET QUA TB_SHIFTER: %0d LOI ===", errors);
        $finish;
    end
endmodule