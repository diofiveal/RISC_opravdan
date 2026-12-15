// Exhaustive RV32C decode check, isolated BPU, cold BHT and one RAS entry.
// From repo root (Verilator):
// $ verilator --binary --timing -Wno-fatal --top-module tb_bpu_rvc_decode \
//   -DSCR1_CFG_RV32IMC_MAX -DSCR1_TRGT_SIMULATION -Iscr1/src/includes \
//   scr1/src/core/pipeline/scr1_pipe_bpu.sv \
//   upgrades/02_branch_prediction/tests/tb_bpu_rvc_decode.sv
// ./obj_dir/Vtb_bpu_rvc_decode
`timescale 1ns/1ps

module tb_bpu_rvc_decode;
    logic clk = 0;
    logic rst_n = 0;
    always #5 clk = ~clk;

    localparam logic [31:0] PC1 = 32'h00001000;
    localparam logic [31:0] PC2 = 32'h00001002;
    localparam logic [31:0] RETURN_PC = 32'h12345678;
    logic [15:0] word_i = 0;
    logic valid_i = 0;
    logic push_i = 0;
    logic pop_i = 0;
    logic pred1, pred2, vld1, vld2;
    logic [31:0] target1, target2;
    int unsigned checked = 0;

    scr1_pipe_bpu dut (
        .clk(clk), .rst_n(rst_n),
        .ch1_pc_i(PC1), .ch1_instr_i({16'h55aa,word_i}),
        .ch1_vld_i(valid_i), .ch1_pred_o(pred1),
        .ch1_target_o(target1), .ch1_predvld_o(vld1),
        .ch2_pc_i(PC2), .ch2_instr_i({16'h0000,word_i}),
        .ch2_vld_i(valid_i), .ch2_pred_o(pred2),
        .ch2_target_o(target2), .ch2_predvld_o(vld2),
        .bpu_flush_i(1'b0),
        .bpu_train_vld_i(1'b0), .bpu_train_pc_i(32'b0),
        .bpu_train_taken_i(1'b0), .bpu_train_target_i(32'b0),
        .bpu_train_push_i(push_i), .bpu_train_push_addr_i(RETURN_PC),
        .bpu_train_is_return_i(pop_i)
    );

    // Reference decode by instruction quadrant and funct3.
    // The compressed immediate layouts follow the RV32C CJ/CB formats.
    task automatic reference_decode(
        input logic [15:0] insn,
        input logic [31:0] pc,
        output logic valid,
        output logic taken,
        output logic [31:0] target
    );
        logic signed [31:0] offset;
        valid = 0;
        taken = 0;
        target = 0;
        offset = 0;
        case (insn[1:0])
            2'b01: begin
                case (insn[15:13])
                    3'b001, 3'b101: begin
                        valid = 1;
                        taken = 1;
                        offset = $signed({insn[12],insn[8],insn[10:9],
                                          insn[6],insn[7],insn[2],
                                          insn[11],insn[5:3],1'b0});
                        target = pc + offset;
                    end
                    3'b110, 3'b111: begin
                        valid = 1; // cold BHT: not taken
                        offset = $signed({insn[12],insn[6:5],insn[2],
                                          insn[11:10],insn[4:3],1'b0});
                        target = pc + offset;
                    end
                    default: ;
                endcase
            end
            2'b10: begin
                // Only C.JR x1 (not C.MV x1,rs2) is a RAS return.
                if (insn == 16'h8082) begin
                    valid = 1;
                    taken = 1;
                    target = RETURN_PC;
                end
            end
            default: ;
        endcase
    endtask

    task automatic check_channel(
        input int channel,
        input logic [31:0] pc,
        input logic actual_vld,
        input logic actual_pred,
        input logic [31:0] actual_target
    );
        logic ev, ep;
        logic [31:0] et;
        reference_decode(word_i, pc, ev, ep, et);
        if ((actual_vld !== ev) || (actual_pred !== ep) ||
            (ev && (actual_target !== et)))
            $fatal(1, "ch%0d insn=%04h got=%b/%b/%08h expected=%b/%b/%08h",
                   channel, word_i, actual_vld, actual_pred, actual_target,
                   ev, ep, et);
        checked++;
    endtask

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
        push_i = 1;
        @(negedge clk);
        push_i = 0;
        valid_i = 1;

        for (int unsigned n = 0; n < 65536; n++) begin
            // 11 denotes a 32-bit instruction prefix, not an RVC word.
            if (n[1:0] != 2'b11) begin
                word_i = n[15:0];
                #1;
                check_channel(1, PC1, vld1, pred1, target1);
                check_channel(2, PC2, vld2, pred2, target2);
            end
        end

        if (checked != 98304)
            $fatal(1, "coverage count %0d, expected 98304", checked);

        word_i = 16'h8082;
        valid_i = 0;
        #1;
        if ({vld1,pred1,vld2,pred2} !== 4'b0000)
            $fatal(1, "invalid channel must not predict");

        @(negedge clk);
        pop_i = 1;
        @(negedge clk);
        pop_i = 0;
        valid_i = 1;
        #1;
        if ({vld1,pred1,vld2,pred2} !== 4'b1010)
            $fatal(1, "empty RAS must not predict a return");

        $display("RVC_DECODE_PASS comparisons=%0d", checked);
        $finish;
    end
endmodule
