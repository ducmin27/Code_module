`timescale 1ns / 1ps

module tb_alu();
    reg  [31:0] a, b;
    reg  [2:0]  alucontrol;
    wire [31:0] result;
    wire [3:0]  aluflags; // {N, Z, C, V}

    integer errors = 0;

    alu dut (
        .a(a), .b(b), .alucontrol(alucontrol),
        .result(result), .aluflags(aluflags)
    );

    task check_alu;
        input [255:0] name;
        input [31:0]  in_a, in_b;
        input [2:0]   in_ctrl;
        input [31:0]  exp_res;
        input [3:0]   exp_flags; // {N, Z, C, V}
        begin
            a = in_a; b = in_b; alucontrol = in_ctrl;
            #5;
            if (result !== exp_res || aluflags !== exp_flags) begin
                $display("[FAIL] %0s: Res=0x%08h (exp 0x%08h) | NZCV=%b (exp %b)",
                         name, result, exp_res, aluflags, exp_flags);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: Res=0x%08h | NZCV=%b", name, result, aluflags);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_alu.vcd");
        $dumpvars(0, tb_alu);
        $display("=== BAT DAU KIEM THU ALU (6 PHEP TOAN & 4 CO NZCV) ===");

        // 000: ADD
        check_alu("ADD thuong (12+20=32)",    32'd12,        32'd20,        3'b000, 32'd32,        4'b0000);
        check_alu("ADD tran khong dau (Z,C)", 32'hFFFF_FFFF, 32'd1,         3'b000, 32'h0000_0000, 4'b0110);
        check_alu("ADD tran co dau (N,V)",    32'h7FFF_FFFF, 32'd1,         3'b000, 32'h8000_0000, 4'b1001);

        // 001: SUB
        check_alu("SUB bang 0 (16-16=0)",     32'd16,        32'd16,        3'b001, 32'd0,         4'b0110);
        check_alu("SUB ra so am (5-10=-5)",   32'd5,         32'd10,        3'b001, 32'hFFFF_FFFB, 4'b1000);
        check_alu("SUB tran co dau (C,V)",    32'h8000_0000, 32'd1,         3'b001, 32'h7FFF_FFFF, 4'b0011);

        // 010: AND (C=0, V=0)
        check_alu("AND logic",                32'hF0F0_00FF, 32'h0FF0_0F0F, 3'b010, 32'h00F0_000F, 4'b0000);

        // 011: ORR (N=1, C=0, V=0)
        check_alu("ORR logic (N=1)",          32'hF000_000F, 32'h0F00_00F0, 3'b011, 32'hFF00_00FF, 4'b1000);

        // 100: EOR (Z=1)
        check_alu("EOR hai so bang nhau",     32'hA5A5_A5A5, 32'hA5A5_A5A5, 3'b100, 32'h0000_0000, 4'b0100);

        // 101: MOV / SHIFT (Pass-through SrcB)
        check_alu("MOV truyen thang SrcB",    32'h1234_5678, 32'hCAFE_BABE, 3'b101, 32'hCAFE_BABE, 4'b1000);

        $display("=== KET QUA TB_ALU: %0d LOI ===", errors);
        $finish;
    end
endmodule