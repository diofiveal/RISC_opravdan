`timescale 1ns/1ps

module tb_bpu_ras;
    logic clk = 0;
    logic rst_n = 0;
    always #5 clk = ~clk;

    logic push = 0, pop = 0, flush = 0;
    logic [31:0] addr = 0;
    logic p1, p2, v1, v2;
    logic [31:0] t1, t2;
    logic [31:0] model [0:7];
    int count = 0;
    int checks = 0;

    scr1_pipe_bpu dut (
        .clk(clk), .rst_n(rst_n),
        .ch1_pc_i(32'h1000), .ch1_instr_i(32'h00008067),
        .ch1_vld_i(1'b1), .ch1_pred_o(p1),
        .ch1_target_o(t1), .ch1_predvld_o(v1),
        .ch2_pc_i(32'h1002), .ch2_instr_i(32'h00008082),
        .ch2_vld_i(1'b1), .ch2_pred_o(p2),
        .ch2_target_o(t2), .ch2_predvld_o(v2),
        .bpu_flush_i(flush),
        .bpu_train_vld_i(1'b0), .bpu_train_pc_i(32'b0),
        .bpu_train_taken_i(1'b0), .bpu_train_target_i(32'b0),
        .bpu_train_push_i(push), .bpu_train_push_addr_i(addr),
        .bpu_train_is_return_i(pop)
    );

    task automatic check_top;
        if ({v1,v2} !== 2'b11)
            $fatal(1, "return decode");
        if ((p1 !== (count != 0)) || (p2 !== (count != 0)))
            $fatal(1, "occupancy=%0d", count);
        if (count > 0) begin
            if ((t1 !== model[count-1]) || (t2 !== model[count-1]))
                $fatal(1, "count=%0d expected=%h got=%h/%h",
                       count, model[count-1], t1, t2);
        end
        checks++;
    endtask

    task automatic step(input bit ps, input bit pp, input bit fl,
                        input logic [31:0] a);
        @(negedge clk);
        push = ps;
        pop = pp;
        flush = fl;
        addr = a;
        #1;
        check_top();
        @(posedge clk);
        if (fl) count = 0;
        else if (pp) begin
            if (count > 0) count--;
        end else if (ps) begin
            if (count == 8) begin
                for (int i = 0; i < 7; i++) model[i] = model[i+1];
                model[7] = a;
            end else begin
                model[count] = a;
                count++;
            end
        end
        #1;
        check_top();
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        #1;
        check_top();
        step(0,1,0,0);
        for (int i = 1; i <= 9; i++)
            step(1,0,0,32'h2000 + 4*i);
        repeat (9) step(0,1,0,0);

        for (int i = 0; i < 33; i++)
            step(1,0,0,32'h3000 + 4*i);
        repeat (3) step(0,1,0,0);
        repeat (3) step(1,0,0,32'h4000);
        repeat (9) step(0,1,0,0);

        step(1,0,0,32'h5000);
        step(1,0,0,32'h5004);
        step(1,1,0,32'h5008);
        step(1,0,1,32'h500c);
        step(0,1,0,0);
        step(1,0,0,32'h6000);

        @(negedge clk);
        push = 0;
        pop = 0;
        flush = 0;
        rst_n = 0;
        count = 0;
        #1;
        check_top();
        rst_n = 1;
        step(1,0,0,32'h7000);
        step(0,1,0,0);

        $display("RAS_PASS checks=%0d", checks);
        $finish;
    end
endmodule
