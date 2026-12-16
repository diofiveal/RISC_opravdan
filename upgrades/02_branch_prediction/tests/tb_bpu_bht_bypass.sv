`timescale 1ns/1ps

module tb_bpu_bht_bypass;
    logic clk = 0;
    logic rst_n = 0;
    always #5 clk = ~clk;

    localparam logic [31:0] A = 32'h1000;
    localparam logic [31:0] B = 32'h2000;
    localparam logic [31:0] C = 32'h1004;
    logic [31:0] pc1 = A, pc2 = B, train_pc = A;
    logic train_vld = 0, taken = 0, valid = 1;
    logic flush = 0;
    logic p1, p2, v1, v2;
    logic [31:0] t1, t2;
    int checks = 0;

    scr1_pipe_bpu dut (
        .clk(clk), .rst_n(rst_n),
        .ch1_pc_i(pc1), .ch1_instr_i(32'h00000063),
        .ch1_vld_i(valid), .ch1_pred_o(p1),
        .ch1_target_o(t1), .ch1_predvld_o(v1),
        .ch2_pc_i(pc2), .ch2_instr_i(32'h0000c001),
        .ch2_vld_i(valid), .ch2_pred_o(p2),
        .ch2_target_o(t2), .ch2_predvld_o(v2),
        .bpu_flush_i(flush),
        .bpu_train_vld_i(train_vld), .bpu_train_pc_i(train_pc),
        .bpu_train_taken_i(taken), .bpu_train_target_i(32'b0),
        .bpu_train_push_i(1'b0), .bpu_train_push_addr_i(32'b0),
        .bpu_train_is_return_i(1'b0)
    );

    task automatic expect_pred(input bit a, input bit b);
        if ({v1,v2} !== {valid,valid})
            $fatal(1, "valid mismatch");
        if ({p1,p2} !== {a,b})
            $fatal(1, "pc=%h/%h train=%h taken=%b got=%b%b expected=%b%b",
                   pc1,pc2,train_pc,taken,p1,p2,a,b);
        checks++;
    endtask

    task automatic train(input logic [31:0] pc, input bit result,
                         input bit before1, input bit before2,
                         input bit after1, input bit after2);
        @(negedge clk);
        train_pc = pc;
        taken = result;
        train_vld = 1;
        #1;
        expect_pred(before1,before2);
        @(posedge clk);
        #1;
        train_vld = 0;
        #1;
        expect_pred(after1,after2);
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        #1;
        expect_pred(0,0);

        // Same index, different tags: old value until write edge.
        train(A,1,1,0,1,0);
        train(B,0,1,0,0,0);
        train(A,1,1,0,1,0);
        train(B,1,1,1,0,1);
        train(A,0,0,1,0,0);
        train(B,1,0,1,0,1);

        // Same tag on both channels: forward and saturate.
        @(negedge clk);
        pc1 = B;
        pc2 = B;
        #1;
        expect_pred(1,1);
        train(B,1,1,1,1,1);
        train(B,1,1,1,1,1);
        train(B,0,1,1,1,1);
        train(B,0,0,0,0,0);
        train(B,0,0,0,0,0);
        train(B,0,0,0,0,0);
        train(B,1,0,0,0,0);
        train(B,1,1,1,1,1);

        // Different index must not affect B.
        train(C,0,1,1,1,1);

        // BHT preserves history across FENCE.I, not reset.
        @(negedge clk);
        flush = 1;
        @(negedge clk);
        flush = 0;
        #1;
        expect_pred(1,1);
        valid = 0;
        #1;
        expect_pred(0,0);
        valid = 1;
        rst_n = 0;
        #1;
        expect_pred(0,0);

        $display("BHT_BYPASS_PASS checks=%0d", checks);
        $finish;
    end
endmodule
