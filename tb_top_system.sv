`timescale 1ns / 1ps

module tb_top_system();
    reg         clk, reset;
    wire [31:0] writedata, dataadr;
    wire        memwrite;

    integer cycle = 0;
    reg pass1 = 0;

    top dut (
        .clk(clk), .reset(reset),
        .writedata(writedata), .dataadr(dataadr),
        .memwrite(memwrite)
    );

    // Xung nhip 10ns (bat dau muc 1 de PC=0x00 duoc in ngay CK 01 sau reset=22ns)
    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    initial begin
        $dumpfile("tb_top_system.vcd");
        $dumpvars(0, tb_top_system);
        $display("=== BAT DAU KIEM THU TOAN HE THONG (TOP) ===");
        reset = 1;
        #22;
        reset = 0;
    end

    always @(negedge clk) begin
        if (!reset) begin
            cycle = cycle + 1;
            $display("CK %02d | Time=%0t ns | PC=0x%02h | Instr=0x%08h | Addr=%0d | WData=%0d | MW=%b",
                     cycle, $time, dut.pc, dut.instr, dataadr, writedata, memwrite);

            if (memwrite) begin
                if (dataadr === 32'd101 && writedata === 32'd32) begin
                    $display("  --> [PASS 1] Lenh STR dau tien thanh cong: Mem[101] = 32 (CK %0d)", cycle);
                    pass1 = 1;
                end else if (dataadr === 32'd101 && writedata === 32'd52 && pass1) begin
                    $display("  --> [PASS 2] HOAN TAT CHUONG TRINH! Mem[101] = 52 tai chu ky %0d.", cycle);
                    $display("=== KET QUA TB_TOP_SYSTEM: PASS (0 LOI) ===");
                    $finish;
                end else begin
                    $display("  --> [FAIL] Gia tri ghi sai: Addr=%0d, WData=%0d", dataadr, writedata);
                    $finish;
                end
            end

            if (cycle > 20) begin
                $display("[FAIL] TIMEOUT - Khong dat duoc ket qua sau 20 chu ky!");
                $finish;
            end
        end
    end
endmodule