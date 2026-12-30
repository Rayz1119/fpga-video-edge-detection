`include "param.v"
module capture(
    input clk,
    input rst_n,
    input enable,
    input vsync,
    input href,
    input [7:0] din,
    output [15:0] dout,
    output dout_sop,
    output dout_eop,
    output dout_vld
);

reg [11:0] cnt_h;
wire add_cnt_h;
wire end_cnt_h;
reg [9:0] cnt_v;
wire add_cnt_v;
wire end_cnt_v;
reg [1:0] vsync_r;
wire vsync_nedge;
reg flag;
reg [15:0] data;
reg data_vld;
reg data_sop;
reg data_eop;

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) begin
        cnt_h <= 0;
    end
    else if(add_cnt_h) begin
        if(end_cnt_h)
            cnt_h <= 0;
        else
            cnt_h <= cnt_h+1;
    end
end
assign add_cnt_h = flag & href;
assign end_cnt_h = add_cnt_h && cnt_h == (`H_AP << 1)-1;

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) begin
        cnt_v <= 0;
    end
    else if(add_cnt_v) begin
        if(end_cnt_v)
            cnt_v <= 0;
        else
            cnt_v <= cnt_v+1;
    end
end
assign add_cnt_v = end_cnt_h;
assign end_cnt_v = add_cnt_v && cnt_v == `V_AP-1;

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        vsync_r <= 2'b00;
    end
    else begin
        vsync_r <= {vsync_r[0], vsync};
    end
end
assign vsync_nedge = vsync_r[1] & ~vsync_r[0];

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        flag <= 1'b0;
    end
    else if(enable & vsync_nedge) begin 
        flag <= 1'b1;
    end
    else if(end_cnt_v)begin
        flag <= 1'b0;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        data <= 0;
    end
    else begin
        data <= {data[7:0], din}; 
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        data_sop <= 1'b0;
        data_eop <= 1'b0;
        data_vld <= 1'b0;
    end
    else begin
        data_sop <= add_cnt_h && cnt_h == 2-1 && cnt_v == 0;
        data_eop <= end_cnt_v;
        data_vld <= add_cnt_h && cnt_h[0] == 1'b1;
    end
end

assign dout = data;
assign dout_sop = data_sop;
assign dout_eop = data_eop;
assign dout_vld = data_vld;

endmodule