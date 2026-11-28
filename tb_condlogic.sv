`timescale 1ns / 1ps

module tb_condlogic();
    reg        clk, reset;
    reg  [3:0] cond, aluflags;
    reg  [1:0] flagw;
    reg        pcs, regw, memw;
    wire       pcsrc, regwrite, memwrite;

    integer errors = 0;

    condlogic dut (
        .clk(clk), .reset(reset),
        .cond(cond), .aluflags(aluflags), .flagw(flagw),
        .pcs(pcs), .regw(regw), .memw(memw),
        .pcsrc(pcsrc), .regwrite(regwrite), .memwrite(memwrite)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Task nap co NZCV moi (dung Cond = AL = 4'b1110)
    task load_flags;
        input [3:0] new_nzcv;
        input [1:0] fw;
        begin
            @(negedge clk);
            cond = 4'b1110; // AL
            aluflags = new_nzcv;
            flagw = fw;
            pcs = 0; regw = 0; memw = 0;
            @(posedge clk); #1;
            flagw = 2'b00;
        end
    endtask

    // Task kiem tra CondEx thong qua 3 cong dau ra
    task check_cond;
        input [255:0] name;
        input [3:0]   test_cond;
        input         exp_ex;
        begin
            @(negedge clk);
            cond = test_cond;
            pcs = 1; regw = 1; memw = 1;
            #2;
            if (pcsrc !== exp_ex || regwrite !== exp_ex || memwrite !== exp_ex) begin
                $display("[FAIL] %0s (cond=%b): Actual={%b,%b,%b} | Exp=%b",
                         name, test_cond, pcsrc, regwrite, memwrite, exp_ex);
                errors = errors + 1;
            end else begin
                $display("[PASS] %0s (cond=%b) -> CondEx=%b", name, test_cond, exp_ex);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_condlogic.vcd");
        $dumpvars(0, tb_condlogic);
        $display("=== BAT DAU KIEM THU CONDLOGIC (15 DIEU KIEN ARM) ===");

        reset = 1; cond = 4'b1110; aluflags = 0; flagw = 0;
        pcs = 0; regw = 0; memw = 0;
        #12; reset = 0;

        // 1. Nap NZCV = 0110 (N=0, Z=1, C=1, V=0) -> nhu sau lenh SUBS 16-16=0
        load_flags(4'b0110, 2'b11);
        check_cond("EQ khi Z=1",     4'b0000, 1'b1);
        check_cond("NE khi Z=1",     4'b0001, 1'b0);
        check_cond("CS/HS khi C=1",  4'b0010, 1'b1);
        check_cond("CC/LO khi C=1",  4'b0011, 1'b0);
        check_cond("MI khi N=0",     4'b0100, 1'b0);
        check_cond("PL khi N=0",     4'b0101, 1'b1);
        check_cond("VS khi V=0",     4'b0110, 1'b0);
        check_cond("VC khi V=0",     4'b0111, 1'b1);
        check_cond("HI (C&~Z)=0",    4'b1000, 1'b0);
        check_cond("LS ~(C&~Z)=1",   4'b1001, 1'b1);
        check_cond("GE (N==V)=1",    4'b1010, 1'b1);
        check_cond("LT (N!=V)=0",    4'b1011, 1'b0);
        check_cond("GT (~Z&GE)=0",   4'b1100, 1'b0);
        check_cond("LE ~(~Z&GE)=1",  4'b1101, 1'b1);
        check_cond("AL (Always)=1",  4'b1110, 1'b1);

        // 2. Chi cap nhat N,Z (flagw=10) thanh 10, giu nguyen C,V = 10 -> NZCV = 1010
        load_flags(4'b1001, 2'b10); // aluflags[1:0]=01 phai bi BO QUA vi flagw[0]=0
        check_cond("Sau flagw=10: MI (N=1)",  4'b0100, 1'b1);
        check_cond("Sau flagw=10: CS (C=1)",  4'b0010, 1'b1); // Van giu C=1 cu!
        check_cond("Sau flagw=10: VC (V=0)",  4'b0111, 1'b1); // Van giu V=0 cu!
        check_cond("Sau flagw=10: HI (C&~Z)", 4'b1000, 1'b1);
        check_cond("Sau flagw=10: LT (N!=V)", 4'b1011, 1'b1);

        // 3. Nap NZCV = 1001 (N=1, Z=0, C=0, V=1) -> N==V nen GE=1, GT=1
        load_flags(4'b1001, 2'b11);
        check_cond("VS khi V=1",     4'b0110, 1'b1);
        check_cond("GE (N=1,V=1)",   4'b1010, 1'b1);
        check_cond("GT (~Z & GE)",   4'b1100, 1'b1);

        $display("=== KET QUA TB_CONDLOGIC: %0d LOI ===", errors);
        $finish;
    end
endmodule