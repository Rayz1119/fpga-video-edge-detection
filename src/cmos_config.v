`include "param.v"
module cmos_config(
    input clk,
    input rst_n,
    output req,
    output [3:0] cmd,
    output [7:0] dout,
    input done,
    output config_done
);

localparam WAIT = 4'b0001,
IDLE = 4'b0010,
WREQ = 4'b0100,
WRITE = 4'b1000;
parameter DELAY = 1000_000;

reg [3:0] state_c;
reg [3:0] state_n;
reg [19:0] cnt0;
wire add_cnt0 /* synthesis syn_keep*/;
wire end_cnt0 /* synthesis syn_keep*/;
reg [1:0] cnt1;
wire add_cnt1 /* synthesis syn_keep*/;
wire end_cnt1 /* synthesis syn_keep*/;
reg config_flag;
reg [23:0] lut_data;
reg tran_req;
reg [3:0] tran_cmd;
reg [7:0] tran_dout;

wire wait2idle;
wire idle2wreq;
wire write2wreq;
wire write2idle;

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        state_c <= WAIT;
    end
    else begin
        state_c <= state_n;
    end
end

always @(*) begin
    case(state_c)
        WAIT : begin
            if(wait2idle)
                state_n = IDLE;
            else
                state_n = state_c;
        end
        IDLE : begin
            if(idle2wreq)
                state_n = WREQ;
            else
                state_n = state_c;
        end
        WREQ: state_n = WRITE;
        WRITE : begin
            if(write2wreq)
                state_n = WREQ;
            else if (write2idle)
                state_n = IDLE;
            else
                state_n = state_c;
        end
        default: state_n = IDLE;
    endcase
end

assign wait2idle = state_c == WAIT && end_cnt0;
assign idle2wreq = state_c == IDLE && config_flag;
assign write2wreq = state_c == WRITE && done && ~end_cnt1;
assign write2idle = state_c == WRITE && end_cnt1;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        cnt0 <= 0;
    end
    else if(add_cnt0)begin
        if(end_cnt0)
            cnt0 <= 0;
        else
            cnt0 <= cnt0 + 1;
    end
end
assign add_cnt0 = state_c == WAIT || state_c == WRITE && end_cnt1;
assign end_cnt0 = add_cnt0 && cnt0 == ((state_c == WAIT) ? (DELAY-1) : (`REG_NUM-1));

always @(posedge clk or negedge rst_n)begin
    if(!rst_n)begin
        cnt1 <= 0;
    end
    else if(add_cnt1)begin
        if(end_cnt1)
            cnt1 <= 0;
        else
            cnt1 <= cnt1 + 1;
    end
end
assign add_cnt1 = state_c == WRITE && done;
assign end_cnt1 = add_cnt1 && cnt1 == 4-1;

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        config_flag <= 1'b1;
    end
    else if(config_flag & end_cnt0 & state_c != WAIT) begin
        config_flag <= 1'b0;
    end
end

always @(posedge clk or negedge rst_n)begin
    if(~rst_n)begin
        tran_req <= 0;
        tran_cmd <= 0;
        tran_dout <= 0;
    end
    else if(state_c == WREQ)begin
        case(cnt1)
            0: begin
                tran_req <= 1;
                tran_cmd <= {`CMD_START | `CMD_WRITE};
                tran_dout <= `WR_ID;
            end
            1: begin
                tran_req <= 1;
                tran_cmd <= `CMD_WRITE;
                tran_dout <= lut_data[23:16];
            end
            2: begin
                tran_req <= 1;
                tran_cmd <= `CMD_WRITE;
                tran_dout <= lut_data[15:8];
            end
            3: begin
                tran_req <= 1;
                tran_cmd <= {`CMD_STOP | `CMD_WRITE};
                tran_dout <= lut_data[7:0];
            end
            default:tran_req <= 0;
        endcase
    end
    else begin
        tran_req <= 0;
        tran_cmd <= 0;
        tran_dout <= 0;
    end
end

assign config_done = ~config_flag;
assign req = tran_req;
assign cmd = tran_cmd;
assign dout = tran_dout;

always@(*)begin
    case(cnt0)
        //省略lut_data的大量配置数据以保持代码结构清晰，见原图配置段...
        0 : lut_data = {24'h3103_11};
        1 : lut_data = {24'h3008_82};
        253: lut_data = {24'h4741_00};
        default: lut_data = 0;
    endcase
end
endmodule