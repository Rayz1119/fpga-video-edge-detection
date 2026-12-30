`include"param.v"
module sdram_ctrl (
    input clk,
    input clk_in,
    input clk_out,
    input rst_n,
    input [15:0] din,
    input din_sop,
    input din_eop,
    input din_vld,
    input rdreq,
    output [15:0] dout,
    output dout_vld,
    output avm_write,
    output avm_read,
    output [23:0] avm_addr,
    output [15:0] avm_wrdata,
    input [15:0] avs_rddata,
    input avs_rddata_vld,
    input avs_waitrequest
);

localparam IDLE = 4'b0001,
WRITE = 4'b0010,
READ = 4'b0100,
DONE = 4'b1000;

reg [3:0] state_c, state_n;
reg [8:0] cnt;
wire add_cnt, end_cnt;
reg [1:0] wr_bank, rd_bank;
reg [21:0] wr_addr, rd_addr;
wire add_wr_addr, end_wr_addr;
wire add_rd_addr, end_rd_addr;
reg change_bank, wr_finish;
reg [1:0] wr_finish_r;
reg wr_data_flag, wr_flag, rd_flag;
reg flag_sel, prior_flag;
wire idle2write, idle2read, write2done, read2done;

reg [15:0] rd_data;
reg rd_data_vld;

wire [17:0] wfifo_data;
wire wfifo_rdreq, wfifo_wrreq, wfifo_empty, wfifo_full;
wire [17:0] wfifo_q;
wire [10:0] wfifo_usedw;

wire [15:0] rfifo_data, rfifo_q;
wire rfifo_rdreq, rfifo_wrreq, rfifo_empty, rfifo_full;
wire [10:0] rfifo_usedw;

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) state_c <= IDLE;
    else state_c <= state_n;
end

always @(*) begin
    case(state_c)
        IDLE : begin
            if(idle2write) state_n = WRITE;
            else if(idle2read) state_n = READ;
            else state_n = state_c;
        end
        WRITE: begin
            if(write2done) state_n = DONE;
            else state_n = state_c;
        end
        READ : begin
            if (read2done) state_n = DONE;
            else state_n = state_c;
        end
        DONE : state_n = IDLE;
        default: state_n = IDLE;
    endcase
end

assign idle2write = state_c == IDLE && (~prior_flag && wfifo_usedw >= `USER_BL);
assign idle2read = state_c == IDLE && prior_flag && rfifo_usedw <= `RD_UT;
assign write2done = state_c == WRITE && end_cnt;
assign read2done = state_c == READ && end_cnt;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) cnt <= 0;
    else if(add_cnt) begin
        if(end_cnt) cnt <= 0;
        else cnt <= cnt + 1;
    end
end

assign add_cnt = (state_c == WRITE | state_c == READ) & ~avs_waitrequest;
assign end_cnt = add_cnt && cnt== `USER_BL-1;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) rd_flag <= 0;
    else if(rfifo_usedw <= `RD_LT) rd_flag <= 1'b1;
    else if(rfifo_usedw > `RD_UT) rd_flag <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) wr_flag <= 0;
    else if(wfifo_usedw >= `USER_BL) wr_flag <= 1'b1;
    else wr_flag <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) flag_sel <= 0;
    else if(read2done) flag_sel <= 1;
    else if(write2done) flag_sel <= 0;
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) prior_flag <= 0;
    else if(wr_flag && (flag_sel || (~flag_sel && ~rd_flag))) prior_flag <= 1'b0;
    else if(rd_flag && (~flag_sel || (flag_sel && ~wr_flag))) prior_flag <= 1'b1;
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        wr_bank <= 2'b00; rd_bank <= 2'b11;
    end
    else if(change_bank) begin
        wr_bank <= ~wr_bank; rd_bank <= ~rd_bank;
    end
end

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) wr_addr <= 0;
    else if(add_wr_addr) begin
        if(end_wr_addr) wr_addr <= 0;
        else wr_addr <= wr_addr+1;
    end
end
assign add_wr_addr = (state_c == WRITE) && ~avs_waitrequest;
assign end_wr_addr = add_wr_addr && wr_addr == `BURST_MAX-1;

always @(posedge clk or negedge rst_n) begin
    if (rst_n==0) rd_addr <= 0;
    else if(add_rd_addr) begin
        if(end_rd_addr) rd_addr <= 0;
        else rd_addr <= rd_addr+1;
    end
end
assign add_rd_addr = (state_c == READ) && ~avs_waitrequest;
assign end_rd_addr = add_rd_addr && rd_addr == `BURST_MAX-1;

always @(posedge clk or negedge rst_n)begin
    if(~rst_n) wr_finish <= 1'b0;
    else if(wr_finish & wfifo_q[17]) wr_finish <= 1'b1;
    else if(wr_finish && end_rd_addr) wr_finish <= 1'b0;
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) change_bank <= 1'b0;
    else change_bank <= wr_finish && end_rd_addr;
end

always @(posedge clk_in or negedge rst_n) begin
    if(~rst_n) wr_data_flag <= 1'b0;
    else if(wr_data_flag & ~wr_finish_r[1] & din_sop) wr_data_flag <= 1'b1;
    else if(wr_data_flag & din_eop) wr_data_flag <= 1'b0;
end

always @(posedge clk_in or negedge rst_n) begin
    if(~rst_n) wr_finish_r <= 0;
    else wr_finish_r <= {wr_finish_r[0], wr_finish};
end

always @(posedge clk_out or negedge rst_n) begin
    if(~rst_n) begin
        rd_data <= 0; rd_data_vld <= 1'b0;
    end
    else begin
        rd_data <= rfifo_q; rd_data_vld <= rfifo_rdreq;
    end
end

wrfifo wrfifo_inst (
    .aclr (~rst_n), .data (wfifo_data),
    .rdclk (clk), .rdreq (wfifo_rdreq),
    .wrclk (clk_in), .wrreq (wfifo_wrreq),
    .q (wfifo_q), .rdempty(wfifo_empty),
    .rdusedw(wfifo_usedw), .wrfull (wfifo_full)
);

assign wfifo_data = {din_eop, din_sop, din};
assign wfifo_wrreq = ~wfifo_full & din_vld & ((~wr_finish_r[1] & din_sop) || wr_data_flag);
assign wfifo_rdreq = state_c == WRITE && ~avs_waitrequest;

rdfifo u_rdfifo(
    .aclr (~rst_n), .data (rfifo_data),
    .rdclk (clk_out), .rdreq (rfifo_rdreq),
    .wrclk (clk), .wrreq (rfifo_wrreq),
    .q (rfifo_q), .rdempty (rfifo_empty),
    .wrfull (rfifo_full), .wrusedw (rfifo_usedw)
);

assign rfifo_data = avs_rddata;
assign rfifo_wrreq = ~rfifo_full & avs_rddata_vld;
assign rfifo_rdreq = ~rfifo_empty & rdreq;

assign dout = rd_data;
assign dout_vld = rd_data_vld;
assign avm_wrdata = wfifo_q[15:0];
assign avm_write = ~(state_c == WRITE && ~avs_waitrequest);
assign avm_read = ~(state_c == READ && ~avs_waitrequest);
assign avm_addr = (state_c == WRITE) ? {wr_bank[1], wr_addr[21:9], wr_bank[0], wr_addr[8:0]} : 
                  ((state_c == READ) ? {rd_bank[1], rd_addr[21:9], rd_bank[0], rd_addr[8:0]} : 0);

endmodule