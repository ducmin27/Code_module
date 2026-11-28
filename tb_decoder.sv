`timescale 1ns / 1ps

module tb_decoder();
    reg  [1:0] op;
    reg  [5:0] funct;
    reg  [3:0] rd;

    wire [1:0] flagw, immsrc, regsrc;
    wire       pcs, regw, memw, memtoreg, alusrc;
    wire [2:0] alucontrol;

    integer errors = 0;

    decoder dut (
        .op(op), .funct(funct), .rd(rd),
        .flagw(flagw), .pcs(pcs), .regw(regw), .memw(memw),
        .memtoreg(memtoreg), .alusrc(alusrc),
        .immsrc(immsrc), .regsrc(regsrc), .alucontrol(alucontrol)
    );

    task check_dec;
        input [255:0] name;
        input [1:0]   in_op;
        input [5:0]   in_funct;
        input [3:0]   in_rd;
        // Ky vong: {pcs, regw, memw, memtoreg, alusrc, immsrc[1:0], regsrc[1:0], alucontrol[2:0], flagw[1:0]}
        input [13:0]  exp_vec;
        reg   [13:0]  act_vec;
        begin
            op = in_op; funct = in_funct; rd = in_rd;
            #5;
            act_vec = {pcs, regw, memw, memtoreg, alusrc, immsrc, regsrc, alucontrol, flagw};
            if (act_vec !== exp_vec) begin
                $display("[FAIL] %0s:\n       Act={pcs=%b regw=%b memw=%b m2r=%b asrc=%b imm=%b rsrc=%b alu=%b fw=%b}\n       Exp={pcs=%b regw=%b memw=%b m2r=%b asrc=%b imm=%b rsrc=%b alu=%b fw=%b}",
                         name,
                         pcs, regw, memw, memtoreg, alusrc, immsrc, regsrc, alucontrol, flagw,
                         exp_vec[13], exp_vec[12], exp_vec[11], exp_vec[10], exp_vec[9],
                         exp_vec[8:7], exp_vec[6:5], exp_vec[4:2], exp_vec[1:0]);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s", name);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_decoder.vcd");
        $dumpvars(0, tb_decoder);
        $display("=== BAT DAU KIEM THU DECODER ===");

        // Format exp_vec: {pcs, regw, memw, m2r, alusrc, immsrc, regsrc, alucontrol, flagw}
        // 1. Data Processing - Reg (I=0)
        check_dec("ADD Reg (S=0)",   2'b00, 6'b0_0100_0, 4'd3, 14'b0_1_0_0_0_00_00_000_00);
        check_dec("SUBS Reg (S=1)",  2'b00, 6'b0_0010_1, 4'd5, 14'b0_1_0_0_0_00_00_001_11);
        check_dec("ANDS Reg (S=1)",  2'b00, 6'b0_0000_1, 4'd2, 14'b0_1_0_0_0_00_00_010_10);
        check_dec("ORR Reg (S=0)",   2'b00, 6'b0_1100_0, 4'd4, 14'b0_1_0_0_0_00_00_011_00);
        check_dec("EORS Reg (S=1)",  2'b00, 6'b0_0001_1, 4'd6, 14'b0_1_0_0_0_00_00_100_10);
        check_dec("MOV/Shift (S=0)", 2'b00, 6'b0_1101_0, 4'd2, 14'b0_1_0_0_0_00_00_101_00);
        check_dec("CMP Reg (S=1)",   2'b00, 6'b0_1010_1, 4'd0, 14'b0_1_0_0_0_00_00_001_11);

        // 2. Data Processing - Imm (I=1)
        check_dec("MOV Imm (S=0)",   2'b00, 6'b1_1101_0, 4'd0, 14'b0_1_0_0_1_00_00_101_00);
        check_dec("SUBS Imm (S=1)",  2'b00, 6'b1_0010_1, 4'd5, 14'b0_1_0_0_1_00_00_001_11);

        // 3. Ghi truc tiep vao R15 -> PCS = 1
        check_dec("ADD R15,R1,R2",   2'b00, 6'b0_0100_0, 4'd15, 14'b1_1_0_0_0_00_00_000_00);

        // 4. Memory LDR (L=1) & STR (L=0)
        check_dec("LDR (Op=01,L=1)", 2'b01, 6'b011001,   4'd6, 14'b0_1_0_1_1_01_00_000_00);
        check_dec("STR (Op=01,L=0)", 2'b01, 6'b011000,   4'd3, 14'b0_0_1_0_1_01_10_000_00);

        // 5. Branch (Op=10)
        check_dec("Branch (Op=10)",  2'b10, 6'b100000,   4'd0, 14'b1_0_0_0_1_10_01_000_00);

        $display("=== KET QUA TB_DECODER: %0d LOI ===", errors);
        $finish;
    end
endmodule