`timescale 1ns / 1ps

module tb_arm_single_core();
    reg         clk, reset;
    wire [31:0] pc, aluresult, writedata;
    wire        memwrite;
    wire [31:0] instr, readdata;

    // Bo nho lenh va du lieu gia lap nam ngay trong testbench
    reg [31:0] mock_imem [0:31];
    reg [31:0] mock_dmem [0:31];

    integer cycle = 0;
    integer errors = 0;
    reg pass1 = 0, pass2 = 0;

    arm_single dut (
        .clk(clk), .reset(reset),
        .pc(pc), .instr(instr),
        .memwrite(memwrite),
        .aluresult(aluresult), .writedata(writedata),
        .readdata(readdata)
    );

    assign instr    = mock_imem[pc[6:2]];
    assign readdata = mock_dmem[aluresult[6:2]];

    always @(posedge clk) begin
        if (memwrite) mock_dmem[aluresult[6:2]] <= writedata;
    end

    // Xung nhip 10ns (bat dau muc 1 de PC=0x00 duoc in ngay CK 01 sau reset=22ns)
    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    initial begin
        $dumpfile("tb_arm_single_core.vcd");
        $dumpvars(0, tb_arm_single_core);

        // Nap chuong trinh mo rong kiem tra AND, ORR, EOR, BNE (khong nhay), BEQ (nhay), STR, LDR, LSL
        mock_imem[0]  = 32'hE3A0000F; // 0x00: MOV  R0, #0x0F        -> R0 = 15
        mock_imem[1]  = 32'hE3A01033; // 0x04: MOV  R1, #0x33        -> R1 = 51
        mock_imem[2]  = 32'hE0002001; // 0x08: AND  R2, R0, R1       -> R2 = 0x03 (3)
        mock_imem[3]  = 32'hE1803001; // 0x0C: ORR  R3, R0, R1       -> R3 = 0x3F (63)
        mock_imem[4]  = 32'hE0204001; // 0x10: EOR  R4, R0, R1       -> R4 = 0x3C (60)
        mock_imem[5]  = 32'hE2525003; // 0x14: SUBS R5, R2, #3       -> R5 = 0, Z = 1
        mock_imem[6]  = 32'h1A000000; // 0x18: BNE  +0               -> Z=1 nen KHONG nhay -> PC=0x1C
        mock_imem[7]  = 32'hE0836004; // 0x1C: ADD  R6, R3, R4       -> R6 = 63 + 60 = 123 (0x7B)
        mock_imem[8]  = 32'h0A000000; // 0x20: BEQ  +0               -> Z=1 nen NHAY -> PC=0x28
        mock_imem[9]  = 32'hE3A060FF; // 0x24: MOV  R6, #0xFF        -> BI BO QUA!
        mock_imem[10] = 32'hE5856010; // 0x28: STR  R6, [R5, #16]    -> Mem[16] = 123
        mock_imem[11] = 32'hE5957010; // 0x2C: LDR  R7, [R5, #16]    -> R7 = 123
        mock_imem[12] = 32'hE1A08087; // 0x30: LSL  R8, R7, #1       -> R8 = 246
        mock_imem[13] = 32'hE5858014; // 0x34: STR  R8, [R5, #20]    -> Mem[20] = 246

        $display("=== BAT DAU KIEM THU DOC LAP LOI ARM_SINGLE ===");
        reset = 1;
        #22;
        reset = 0;
    end

    always @(negedge clk) begin
        if (!reset) begin
            cycle = cycle + 1;
            $display("CK %02d | PC=0x%02h | Instr=0x%08h | ALU=%0d | WData=%0d | MW=%b",
                     cycle, pc, instr, aluresult, writedata, memwrite);

            if (memwrite) begin
                if (aluresult === 32'd16 && writedata === 32'd123) begin
                    $display("  --> [PASS 1] AND/ORR/EOR/SUBS/BNE(not taken)/BEQ(taken)/STR OK: Mem[16] = 123");
                    pass1 = 1;
                end else if (aluresult === 32'd20 && writedata === 32'd246) begin
                    $display("  --> [PASS 2] LDR/LSL/STR OK: Mem[20] = 246");
                    pass2 = 1;
                    if (pass1 && pass2)
                        $display("=== KET QUA TB_ARM_SINGLE_CORE: PASS (0 LOI) ===");
                    $finish;
                end else begin
                    $display("  --> [FAIL] Ghi sai gia tri: Addr=%0d, Data=%0d", aluresult, writedata);
                    errors = errors + 1;
                    $finish;
                end
            end

            if (cycle > 25) begin
                $display("[FAIL] TIMEOUT - Chuong trinh khong hoan tat sau 25 chu ky!");
                $finish;
            end
        end
    end
endmodule