module sobel(
    input clk,
    input rst_n,
    input din,
    input din_sop,
    input din_eop,
    input din_vld,
    output dout,
    output dout_sop,
    output dout_eop,
    output dout_vld
);

wire taps0, taps1, taps2;
reg line0_0, line0_1, line0_2;
reg line1_0, line1_1, line1_2;
reg line2_0, line2_1, line2_2;
reg [3:0] sop, eop, vld;
reg [2:0] x0_sum, x2_sum, y0_sum, y2_sum;
reg [3:0] x_abs, y_abs, g;

sobel_line_buf sobel_line_buf_inst (
    .aclr (~rst_n),
    .clken (din_vld),
    .clock (clk),
    .shiftin (din),
    .shiftout (),
    .taps0x (taps0),
    .taps1x (taps1),
    .taps2x (taps2)
);

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        line0_0 <= 0; line0_1 <= 0; line0_2 <= 0;
        line1_0 <= 0; line1_1 <= 0; line1_2 <= 0;
        line2_0 <= 0; line2_1 <= 0; line2_2 <= 0;
    end
    else if(vld[0]) begin
        line0_0 <= taps0; line0_1 <= line0_0; line0_2 <= line0_1;
        line1_0 <= taps1; line1_1 <= line1_0; line1_2 <= line1_1;
        line2_0 <= taps2; line2_1 <= line2_0; line2_2 <= line2_1;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        x0_sum <= 0; x2_sum <= 0;
        y0_sum <= 0; y2_sum <= 0;
    end
    else if(vld[1])begin
        x0_sum <= {2'd0, line0_0} + {1'd0, line0_1, 1'd0} + {2'd0, line0_2};
        x2_sum <= {2'd0, line2_0} + {1'd0, line2_1, 1'd0} + {2'd0, line2_2};
        y0_sum <= {2'd0, line0_0} + {1'd0, line1_0, 1'd0} + {2'd0, line2_0};
        y2_sum <= {2'd0, line0_2} + {1'd0, line1_2, 1'd0} + {2'd0, line2_2};
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n) begin
        x_abs <= 0;
        y_abs <= 0;
    end
    else if(vld[2])begin
        x_abs <= (x0_sum >= x2_sum) ? (x0_sum - x2_sum) : (x2_sum - x0_sum);
        y_abs <= (y0_sum >= y2_sum) ? (y0_sum - y2_sum) : (y2_sum - y0_sum);
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        g <= 0;
    end
    else if(vld[3])begin
        g <= x_abs + y_abs;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(~rst_n)begin
        sop <= 0; eop <= 0; vld <= 0;
    end
    else begin
        sop <= {sop[2:0], din_sop};
        eop <= {eop[2:0], din_eop};
        vld <= {vld[2:0], din_vld};
    end
end

assign dout = g >= 3;
assign dout_sop = sop[3];
assign dout_eop = eop[3];
assign dout_vld = vld[3];

endmodule