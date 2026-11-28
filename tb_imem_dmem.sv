`timescale 1ns / 1ps

module tb_imem_dmem();
    // Tin hieu cho IMEM
    reg  [31:0] imem_a;
    wire [31:0] imem_rd;

    // Tin hieu cho DMEM
    reg         clk, we;
    reg  [31:0] dmem_a, dmem_wd;
    wire [31:0] dmem_rd;

    integer errors = 0;

    imem dut_imem (.a(imem_a), .rd(imem_rd));
    dmem dut_dmem (.clk(clk), .we(we), .a(dmem_a), .wd(dmem_wd), .rd(dmem_rd));

    initial clk = 0;
    always #5 clk = ~clk;

    task check_imem;
        input [31:0] addr, exp_instr;
        begin
            imem_a = addr; #2;
            if (imem_rd !== exp_instr) begin
                $display("[FAIL] IMEM[0x%02h]: Actual=0x%08h | Expected=0x%08h", addr, imem_rd, exp_instr);
                errors = errors + 1;
            end else begin
                $display("[PASS] IMEM[0x%02h] = 0x%08h", addr, imem_rd);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_imem_dmem.vcd");
        $dumpvars(0, tb_imem_dmem);
        $display("=== BAT DAU KIEM THU IMEM & DMEM ===");

        // 1. Kiem tra du 12 lenh trong IMEM
        check_imem(32'h00, 32'hE3A00005); // MOV R0, #5
        check_imem(32'h04, 32'hE3A0100C); // MOV R1, #12
        check_imem(32'h08, 32'hE1A02100); // LSL R2, R0, #2
        check_imem(32'h0C, 32'hE0813002); // ADD R3, R1, R2
        check_imem(32'h10, 32'hE1A040A3); // LSR R4, R3, #1
        check_imem(32'h14, 32'hE2545010); // SUBS R5, R4, #16
        check_imem(32'h18, 32'h0A000000); // BEQ target
        check_imem(32'h1C, 32'hE3A040FF); // MOV R4, #255
        check_imem(32'h20, 32'hE5803060); // STR R3, [R0, #96]
        check_imem(32'h24, 32'hE5906060); // LDR R6, [R0, #96]
        check_imem(32'h28, 32'hE0867002); // ADD R7, R6, R2
        check_imem(32'h2C, 32'hE5807060); // STR R7, [R0, #96]

        // 2. Kiem tra ghi & doc DMEM
        we = 0; dmem_a = 0; dmem_wd = 0;

        // Ghi 32 vao dia chi 101 (word 25 -> 101 >> 2 = 25)
        @(negedge clk); we = 1; dmem_a = 32'd101; dmem_wd = 32'd32;
        @(posedge clk); #2;
        we = 0;
        if (dmem_rd !== 32'd32) begin
            $display("[FAIL] DMEM[101] doc lai sau ghi: Actual=%0d", dmem_rd);
            errors = errors + 1;
        end else $display("[PASS] DMEM[101] ghi/doc = %0d", dmem_rd);

        // Kiem tra can le word: dia chi 100 cung tro toi RAM[25]
        dmem_a = 32'd100; #2;
        if (dmem_rd !== 32'd32) begin
            $display("[FAIL] DMEM word-align addr 100: Actual=%0d", dmem_rd);
            errors = errors + 1;
        end else $display("[PASS] DMEM word-align addr 100 == addr 101 (%0d)", dmem_rd);

        // Kiem tra khoa ghi khi we = 0
        @(negedge clk); we = 0; dmem_a = 32'd100; dmem_wd = 32'hDEAD_BEEF;
        @(posedge clk); #2;
        if (dmem_rd !== 32'd32) begin
            $display("[FAIL] DMEM khoa ghi khi we=0: Actual=0x%08h", dmem_rd);
            errors = errors + 1;
        end else $display("[PASS] DMEM bao toan gia tri khi we=0");

        // Ghi o nho khac (dia chi 0x10 -> word 4)
        @(negedge clk); we = 1; dmem_a = 32'h10; dmem_wd = 32'hCAFE_1234;
        @(posedge clk); #2; we = 0;
        if (dmem_rd !== 32'hCAFE_1234) begin
            $display("[FAIL] DMEM[0x10]: Actual=0x%08h", dmem_rd);
            errors = errors + 1;
        end else $display("[PASS] DMEM[0x10] = 0x%08h", dmem_rd);

        $display("=== KET QUA TB_IMEM_DMEM: %0d LOI ===", errors);
        $finish;
    end
endmodule