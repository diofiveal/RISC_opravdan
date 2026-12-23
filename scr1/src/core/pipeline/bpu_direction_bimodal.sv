`timescale 1ns/1ps

module bpu_direction_bimodal #(
    parameter integer INDEX_BITS = 8,
    parameter integer PC_LSB = 2,
    parameter logic [1:0] RESET_CTR = 2'b00,
    parameter bit WRITE_FORWARD = 1'b0
) (
    input  logic clk,
    input  logic rst_n,
    input  logic clear_i,
    input  logic [31:0] pc1_i, pc2_i,
    input  logic valid1_i, valid2_i,
    output logic taken1_o, taken2_o,
    input  logic train_valid_i,
    input  logic [31:0] train_pc_i,
    input  logic train_taken_i
);
    localparam integer ENTRIES = 1 << INDEX_BITS;
    logic [ENTRIES-1:0][1:0] ctr;
    logic [INDEX_BITS-1:0] idx1, idx2, train_idx;
    logic [1:0] train_next, read1, read2;

    function automatic logic [1:0] next_ctr(input logic [1:0] c, input logic t);
        if (t) next_ctr = (c == 2'b11) ? c : c + 2'b01;
        else   next_ctr = (c == 2'b00) ? c : c - 2'b01;
    endfunction

    assign idx1 = pc1_i[PC_LSB +: INDEX_BITS];
    assign idx2 = pc2_i[PC_LSB +: INDEX_BITS];
    assign train_idx = train_pc_i[PC_LSB +: INDEX_BITS];
    assign train_next = next_ctr(ctr[train_idx], train_taken_i);
    assign read1 = (WRITE_FORWARD && train_valid_i && idx1 == train_idx) ? train_next : ctr[idx1];
    assign read2 = (WRITE_FORWARD && train_valid_i && idx2 == train_idx) ? train_next : ctr[idx2];
    assign taken1_o = rst_n && !clear_i && valid1_i && read1[1];
    assign taken2_o = rst_n && !clear_i && valid2_i && read2[1];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (integer i=0; i<ENTRIES; i=i+1) ctr[i] <= RESET_CTR;
        end else if (clear_i) begin
            for (integer i=0; i<ENTRIES; i=i+1) ctr[i] <= RESET_CTR;
        end else if (train_valid_i) begin
            ctr[train_idx] <= train_next;
        end
    end
endmodule
