`include "param.v"
module vga_interface (
    input clk,
    input rst_n,
    input [15:0] din,
    input din_vld,
    output rdy,
    output [15:0] vga_rgb,
    output vga_hsync,
    output vga_vsync
);

reg [10:0] cnt_h;
wire add_cnt_h, end_cnt_h;
reg [9:0] cnt_v;
wire add_cnt_v, end_cnt_v;
reg h_vld, v_vld, hsync, vsync, rd_req;
wire rdreq, wrreq, empty, full;
wire [15:0] q_out;
wire [3:0] usedw;

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) cnt_h <= 0;
    else if(add_cnt_h) begin
        if(end_cnt_h) cnt_h <= 0;
        else cnt_h <= cnt_h+1;
    end
end
assign add_cnt_h = 1;
assign end_cnt_h = add_cnt_h && cnt_h == `H_TP-1;

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) cnt_v <= 0;
    else if(add_cnt_v) begin
        if(end_cnt_v) cnt_v <= 0;
        else cnt_v <= cnt_v+1;
    end
end
assign add_cnt_v = end_cnt_h;
assign end_cnt_v = add_cnt_v && cnt_v == `V_TP-1;

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) h_vld <= 1'b0;
    else if(cnt_h == `H_START-1) h_vld <= 1'b1;
    else if(cnt_h == `H_END-1) h_vld <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) v_vld <= 1'b0;
    else if(end_cnt_h && cnt_v == `V_START) v_vld <= 1'b1;
    else if(end_cnt_h && cnt_v == `V_END) v_vld <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) rd_req <= 1'b0;
    else if(usedw <= 4) rd_req <= 1'b1;
    else if(usedw >= 12) rd_req <= 1'b0;
end

always @(posedge clk or negedge rst_n)begin
    if(~rst_n) hsync <= 0;
    else if(add_cnt_h && cnt_h == `H_SW-1) hsync <= 1'b1;
    else if(add_cnt_h && cnt_h == `H_TP-1) hsync <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) vsync <= 1'b0;
    else if(add_cnt_v && cnt_v == `V_SW-1) vsync <= 1'b1;
    else if(add_cnt_v && cnt_v == `V_TP-1) vsync <= 1'b0;
end

vga_buf u_buf(
    .aclr (~rst_n), .clock (clk), .data (din),
    .rdreq (rdreq), .wrreq (wrreq), .empty (empty),
    .full (full), .q (q_out), .usedw (usedw)
);

assign wrreq = ~full && din_vld;
assign rdreq = ~empty && h_vld && v_vld;

assign rdy = rd_req;
assign vga_rgb = (h_vld & v_vld) ? q_out : 0;
assign vga_hsync = hsync;
assign vga_vsync = vsync;

endmodule