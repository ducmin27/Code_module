`timescale 1ns / 1ps

module tb_datapath();
    reg         clk, reset;
    reg  [1:0]  regsrc, immsrc;
    reg         regwrite, alusrc, memtoreg, pcsrc;
    reg  [2:0]  alucontrol;
    reg  [31:0] instr, readdata;

    wire [3:0]  aluflags;
    wire [31:0] pc, aluresult, writedata;

    integer errors = 0;

    datapath dut (
        .clk(clk), .reset(reset),
        .regsrc(regsrc), .regwrite(regwrite),
        .immsrc(immsrc), .alusrc(alusrc),
        .alucontrol(alucontrol), .memtoreg(memtoreg),
        .pcsrc(pcsrc), .aluflags(aluflags),
        .pc(pc), .instr(instr),
        .aluresult(aluresult), .writedata(writedata),
        .readdata(readdata)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_val;
        input [255:0] msg;
        input [31:0]  actual, expected;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: Actual=%0d (0x%08h) | Expected=%0d (0x%08h)",
                         msg, actual, actual, expected, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: %0d (0x%08h)", msg, actual, actual);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_datapath.vcd");
        $dumpvars(0, tb_datapath);
        $display("=== BAT DAU KIEM THU TICH HOP DATAPATH ===");

        // Reset he thong -> PC = 0x00
        reset = 1; regsrc = 0; regwrite = 0; immsrc = 0;
        alusrc = 0; alucontrol = 0; memtoreg = 0; pcsrc = 0;
        instr = 0; readdata = 0;
        #17; reset = 0;
        check_val("PC sau reset", pc, 32'h00);

        // Chu ky 1: MOV R0, #5 (0xE3A00005)
        @(negedge clk);
        instr = 32'hE3A00005;
        regsrc = 2'b00; regwrite = 1; immsrc = 2'b00; alusrc = 1;
        alucontrol = 3'b101; memtoreg = 0; pcsrc = 0;
        #2; check_val("CK1 MOV R0,#5 -> ALUResult", aluresult, 32'd5);
        @(posedge clk); #1; check_val("PC sau CK1", pc, 32'h04);

        // Chu ky 2: MOV R1, #12 (0xE3A0100C)
        @(negedge clk);
        instr = 32'hE3A0100C;
        regsrc = 2'b00; regwrite = 1; immsrc = 2'b00; alusrc = 1;
        alucontrol = 3'b101; memtoreg = 0; pcsrc = 0;
        #2; check_val("CK2 MOV R1,#12 -> ALUResult", aluresult, 32'd12);
        @(posedge clk); #1; check_val("PC sau CK2", pc, 32'h08);

        // Chu ky 3: LSL R2, R0, #2 (0xE1A02100) -> 5 << 2 = 20
        @(negedge clk);
        instr = 32'hE1A02100;
        regsrc = 2'b00; regwrite = 1; immsrc = 2'b00; alusrc = 0;
        alucontrol = 3'b101; memtoreg = 0; pcsrc = 0;
        #2; check_val("CK3 LSL R2,R0,#2 -> ALUResult", aluresult, 32'd20);
        @(posedge clk); #1; check_val("PC sau CK3", pc, 32'h0C);

        // Chu ky 4: ADD R3, R1, R2 (0xE0813002) -> 12 + 20 = 32
        @(negedge clk);
        instr = 32'hE0813002;
        regsrc = 2'b00; regwrite = 1; immsrc = 2'b00; alusrc = 0;
        alucontrol = 3'b000; memtoreg = 0; pcsrc = 0;
        #2; check_val("CK4 ADD R3,R1,R2 -> ALUResult", aluresult, 32'd32);
        @(posedge clk); #1; check_val("PC sau CK4", pc, 32'h10);

        // Chu ky 5: STR R3, [R0, #96] (0xE5803060) -> Addr=101, WriteData=32
        @(negedge clk);
        instr = 32'hE5803060;
        regsrc = 2'b10; regwrite = 0; immsrc = 2'b01; alusrc = 1;
        alucontrol = 3'b000; memtoreg = 0; pcsrc = 0;
        #2;
        check_val("CK5 STR Addr (R0+96)", aluresult, 32'd101);
        check_val("CK5 STR WriteData (R3)", writedata, 32'd32);
        @(posedge clk); #1; check_val("PC sau CK5", pc, 32'h14);

        // Chu ky 6: LDR R6, [R0, #96] (0xE5906060) voi readdata gia lap = 99
        @(negedge clk);
        instr = 32'hE5906060; readdata = 32'd99;
        regsrc = 2'b00; regwrite = 1; immsrc = 2'b01; alusrc = 1;
        alucontrol = 3'b000; memtoreg = 1; pcsrc = 0;
        #2; check_val("CK6 LDR Addr (R0+96)", aluresult, 32'd101);
        @(posedge clk); #1; check_val("PC sau CK6", pc, 32'h18);

        // Chu ky 7: Branch B +0 (0xEA000000) tai PC=0x18 -> PC_next = 0x18+8+0 = 0x20
        @(negedge clk);
        instr = 32'hEA000000;
        regsrc = 2'b01; regwrite = 0; immsrc = 2'b10; alusrc = 1;
        alucontrol = 3'b000; memtoreg = 0; pcsrc = 1;
        #2; check_val("CK7 Branch target (PC+8+0)", aluresult, 32'h20);
        @(posedge clk); #1; check_val("PC nhay den 0x20", pc, 32'h20);

        // Kiem tra R6 da nhan dung gia tri 99 tu lenh LDR o CK6 (dung MOV R7, R6)
        @(negedge clk);
        instr = 32'hE1A07006; // MOV R7, R6
        regsrc = 2'b00; regwrite = 0; alusrc = 0; alucontrol = 3'b101; memtoreg = 0; pcsrc = 0;
        #2; check_val("Xac nhan R6 = 99 sau LDR", aluresult, 32'd99);

        $display("=== KET QUA TB_DATAPATH: %0d LOI ===", errors);
        $finish;
    end
endmodule