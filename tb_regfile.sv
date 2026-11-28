`timescale 1ns / 1ps

module tb_regfile();
    reg         clk, we3;
    reg  [3:0]  ra1, ra2, wa3;
    reg  [31:0] wd3, r15;
    wire [31:0] rd1, rd2;

    integer i;
    integer errors = 0;

    regfile dut (
        .clk(clk), .we3(we3),
        .ra1(ra1), .ra2(ra2), .wa3(wa3),
        .wd3(wd3), .r15(r15),
        .rd1(rd1), .rd2(rd2)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_rd;
        input [255:0] msg;
        input [31:0]  actual, expected;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: Actual=0x%08h | Expected=0x%08h", msg, actual, expected);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s: 0x%08h", msg, actual);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_regfile.vcd");
        $dumpvars(0, tb_regfile);
        $display("=== BAT DAU KIEM THU REGFILE ===");

        we3 = 0; ra1 = 0; ra2 = 0; wa3 = 0; wd3 = 0; r15 = 32'h0000_0028;

        // 1. Ghi gia tri khac nhau vao tat ca thanh ghi R0 -> R14
        we3 = 1;
        for (i = 0; i < 15; i = i + 1) begin
            @(negedge clk);
            wa3 = i[3:0];
            wd3 = 32'h1000_0000 + (i * 32'd10);
            @(posedge clk);
        end
        @(negedge clk);
        we3 = 0;

        // 2. Doc to hop tren ca 2 cong RD1 va RD2
        for (i = 0; i < 15; i = i + 1) begin
            ra1 = i[3:0];
            ra2 = (14 - i);
            #2;
            if (rd1 !== (32'h1000_0000 + i * 32'd10)) begin
                $display("[FAIL] Doc RD1[R%0d]: Actual=0x%08h", i, rd1);
                errors = errors + 1;
            end
            if (rd2 !== (32'h1000_0000 + (14 - i) * 32'd10)) begin
                $display("[FAIL] Doc RD2[R%0d]: Actual=0x%08h", 14 - i, rd2);
                errors = errors + 1;
            end
        end
        if (errors == 0) $display("[PASS] Ghi & doc dong thoi R0..R14 chinh xac.");

        // 3. Kiem tra khoa ghi khi we3 = 0
        @(negedge clk);
        we3 = 0; wa3 = 4'd3; wd3 = 32'hDEAD_BEEF;
        @(posedge clk); #2;
        ra1 = 4'd3; #1;
        check_rd("Khoa ghi R3 khi we3=0", rd1, 32'h1000_0000 + 32'd30);

        // 4. Kiem tra doc R15 (PCPlus8) va khong cho ghi de R15 vao mang rf
        @(negedge clk);
        we3 = 1; wa3 = 4'd15; wd3 = 32'hBAD0_0000;
        r15 = 32'h0000_0020;
        @(posedge clk); #2;
        ra1 = 4'd15; ra2 = 4'd15; #1;
        check_rd("Doc RD1[R15] = PCPlus8", rd1, 32'h0000_0020);
        check_rd("Doc RD2[R15] = PCPlus8", rd2, 32'h0000_0020);

        // Doi r15 -> rd1/rd2 phai cap nhat ngay lap tuc (to hop)
        r15 = 32'h0000_0034; #1;
        check_rd("Doc to hop R15 sau doi gia tri", rd1, 32'h0000_0034);

        $display("=== KET QUA TB_REGFILE: %0d LOI ===", errors);
        $finish;
    end
endmodule