`timescale 1ns/1ps

`include "scr1_arch_description.svh"

module tb_bpu_d0;
`ifdef SCR1_BPU_D0_PC1
    localparam int PC_LSB = 1;
`else
    localparam int PC_LSB = 2;
`endif
`ifdef SCR1_BPU_D0_512
    localparam int ENTRIES = 512;
`else
    localparam int ENTRIES = 256;
`endif
    localparam int EXPECTED_CHECKS = (10 * ENTRIES + 3 + 4096) * 4 + 4;

    logic clk = 0, rst_n = 0;
    always #5 clk = ~clk;

    logic [31:0] pc1 = 0, pc2 = 0, train_pc = 0;
    logic valid1 = 0, valid2 = 0, train = 0, taken = 0, flush = 0;
    logic p1, p2, v1, v2;
    logic [31:0] t1, t2;
    int model [0:ENTRIES-1];
    int checks = 0, updates = 0;
    logic [31:0] rng = 32'h7c93a561;
    logic [31:0] addr;

    scr1_pipe_bpu dut (
        .clk(clk), .rst_n(rst_n),
        .ch1_pc_i(pc1), .ch1_instr_i(32'h00000063),
        .ch1_vld_i(valid1), .ch1_pred_o(p1),
        .ch1_target_o(t1), .ch1_predvld_o(v1),
        .ch2_pc_i(pc2), .ch2_instr_i(32'h0000c001),
        .ch2_vld_i(valid2), .ch2_pred_o(p2),
        .ch2_target_o(t2), .ch2_predvld_o(v2),
        .bpu_flush_i(flush),
        .bpu_train_vld_i(train), .bpu_train_pc_i(train_pc),
        .bpu_train_taken_i(taken), .bpu_train_target_i(32'b0),
        .bpu_train_push_i(1'b0), .bpu_train_push_addr_i(32'b0),
        .bpu_train_is_return_i(1'b0)
    );

    function automatic int idx(input logic [31:0] pc);
        return int'((pc >> PC_LSB) & (32'(ENTRIES) - 32'd1));
    endfunction

    function automatic logic [31:0] random_word(input logic [31:0] x);
        x = x ^ (x << 13);
        x = x ^ (x >> 17);
        x = x ^ (x << 5);
        return x;
    endfunction

    task automatic check_outputs;
        logic e1, e2;
        e1 = rst_n && valid1 && (model[idx(pc1)] >= 2);
        e2 = rst_n && valid2 && (model[idx(pc2)] >= 2);
        if ({v1,v2,p1,p2} !== {valid1,valid2,e1,e2})
            $fatal(1, "pc=%h/%h train=%h got=%b%b%b%b expected=%b%b%b%b",
                   pc1,pc2,train_pc,v1,v2,p1,p2,valid1,valid2,e1,e2);
        if ((valid1 && t1 !== pc1) || (valid2 && t2 !== pc2))
            $fatal(1, "branch target mismatch");
        checks += 2;
    endtask

    task automatic step(
        input logic [31:0] a, b, w,
        input bit va, vb, en, outcome, fl
    );
        int j;
        @(negedge clk);
        pc1 = a;
        pc2 = b;
        train_pc = w;
        valid1 = va;
        valid2 = vb;
        train = en;
        taken = outcome;
        flush = fl;
        #1;
        check_outputs();
        @(posedge clk);
        if (en) begin
            j = idx(w);
            if (outcome && model[j] < 3) model[j]++;
            if (!outcome && model[j] > 0) model[j]--;
            updates++;
        end
        #1;
        check_outputs();
    endtask

    initial begin
`ifndef SCR1_BPU_D0
        $fatal(1, "compile with SCR1_BPU_D0");
`endif
        foreach (model[i]) model[i] = 0;
        repeat (2) @(negedge clk);
        rst_n = 1;

        for (int i = 0; i < ENTRIES; i++) begin
            addr = 32'h1000 + (32'(i) << PC_LSB);
            step(addr,addr+2,addr,1,1,0,0,0);
            repeat (4) step(addr,addr+2,addr,1,1,1,1,0);
        end
        for (int i = 0; i < ENTRIES; i++) begin
            addr = 32'h1000 + (32'(i) << PC_LSB);
            step(addr,addr+(32'(ENTRIES) << PC_LSB),addr,1,1,0,0,0);
            repeat (4) step(addr,addr+2,addr,1,1,1,0,0);
        end

        // Read during write, aliasing, and history preservation on FENCE.I.
        step(32'h1000,32'h1002,32'h1000,1,1,1,1,0);
        step(32'h1000,32'h1002,32'h1000,1,1,1,1,1);
        step(32'h1000,32'h1002,32'h1000,0,0,0,0,0);

        repeat (4096) begin
            rng = random_word(rng);
            addr = {20'h0,rng[11:1],1'b0};
            step(addr,addr ^ 32'h2,addr,
                 rng[16],rng[17],rng[18],rng[19],rng[20]);
        end

        @(negedge clk);
        train = 0;
        flush = 0;
        valid1 = 1;
        valid2 = 1;
        rst_n = 0;
        foreach (model[i]) model[i] = 0;
        #1;
        check_outputs();
        rst_n = 1;
        #1;
        check_outputs();

        if (checks != EXPECTED_CHECKS)
            $fatal(1, "coverage count %0d", checks);
        $display("D0_PASS PC_LSB=%0d checks=%0d updates=%0d entries=%0d", PC_LSB, checks, updates, ENTRIES);
        $finish;
    end
endmodule
