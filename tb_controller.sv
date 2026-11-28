`timescale 1ns / 1ps

module tb_controller();
    reg         clk, reset;
    reg  [31:12] instr_hi; // Instr[31:12] = {Cond, Op, Funct, Rn, Rd}
    reg  [3:0]  aluflags;

    wire [1:0]  regsrc, immsrc;
    wire        regwrite, alusrc, memwrite, memtoreg, pcsrc;
    wire [2:0]  alucontrol;

    integer errors = 0;

    controller dut (
        .clk(clk), .reset(reset),
        .instr(instr_hi), .aluflags(aluflags),
        .regsrc(regsrc), .regwrite(regwrite),
        .immsrc(immsrc), .alusrc(alusrc),
        .alucontrol(alucontrol), .memwrite(memwrite),
        .memtoreg(memtoreg), .pcsrc(pcsrc)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_ctrl;
        input [255:0] name;
        input [1:0]   exp_regsrc, exp_immsrc;
        input         exp_regw, exp_alusrc, exp_memw, exp_m2r, exp_pcsrc;
        input [2:0]   exp_aluctrl;
        begin
            #2;
            if (regsrc !== exp_regsrc || regwrite !== exp_regw || immsrc !== exp_immsrc ||
                alusrc !== exp_alusrc || alucontrol !== exp_aluctrl ||
                memwrite !== exp_memw || memtoreg !== exp_m2r || pcsrc !== exp_pcsrc) begin
                $display("[FAIL] %0s", name);
                $display("       Act: rsrc=%b rw=%b imm=%b asrc=%b alu=%b mw=%b m2r=%b pcsrc=%b",
                         regsrc, regwrite, immsrc, alusrc, alucontrol, memwrite, memtoreg, pcsrc);
                $display("       Exp: rsrc=%b rw=%b imm=%b asrc=%b alu=%b mw=%b m2r=%b pcsrc=%b",
                         exp_regsrc, exp_regw, exp_immsrc, exp_alusrc, exp_aluctrl, exp_memw, exp_m2r, exp_pcsrc);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s", name);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_controller.vcd");
        $dumpvars(0, tb_controller);
        $display("=== BAT DAU KIEM THU TICH HOP CONTROLLER ===");

        reset = 1; instr_hi = 20'hE3A00; aluflags = 4'b0000;
        #12; reset = 0;

        // 1. MOV R0, #5 (0xE3A00005 -> instr[31:12] = 20'hE3A00)
        @(negedge clk);
        instr_hi = 20'hE3A00; aluflags = 4'b0000;
        check_ctrl("MOV R0, #5", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 3'b101);
        @(posedge clk);

        // 2. SUBS R5, R4, #16 (0xE2545010 -> 20'hE2545), ALU bao Z=1, C=1
        @(negedge clk);
        instr_hi = 20'hE2545; aluflags = 4'b0110;
        check_ctrl("SUBS R5,R4,#16", 2'b00, 2'b00, 1'b1, 1'b1, 1'b0, 1'b0, 1'b0, 3'b001);
        @(posedge clk); // Chot co Z=1, C=1 vao thanh ghi Flags

        // 3. BEQ target (0x0A000000 -> 20'h0A000): Z=1 -> PCSrc PHAI BANG 1
        @(negedge clk);
        instr_hi = 20'h0A000; aluflags = 4'b0000;
        check_ctrl("BEQ (Z=1 -> Taken)", 2'b01, 2'b10, 1'b0, 1'b1, 1'b0, 1'b0, 1'b1, 3'b000);
        @(posedge clk);

        // 4. BNE target (0x1A000000 -> 20'h1A000): Z=1 -> PCSrc PHAI BANG 0 (NOP)
        @(negedge clk);
        instr_hi = 20'h1A000;
        check_ctrl("BNE (Z=1 -> Not Taken)", 2'b01, 2'b10, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 3'b000);
        @(posedge clk);

        // 5. STR R3, [R0, #96] (0xE5803060 -> 20'hE5803)
        @(negedge clk);
        instr_hi = 20'hE5803;
        check_ctrl("STR R3,[R0,#96]", 2'b10, 2'b01, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0, 3'b000);
        @(posedge clk);

        // 6. LDR R6, [R0, #96] (0xE5906060 -> 20'hE5906)
        @(negedge clk);
        instr_hi = 20'hE5906;
        check_ctrl("LDR R6,[R0,#96]", 2'b00, 2'b01, 1'b1, 1'b1, 1'b0, 1'b1, 1'b0, 3'b000);
        @(posedge clk);

        $display("=== KET QUA TB_CONTROLLER: %0d LOI ===", errors);
        $finish;
    end
endmodule