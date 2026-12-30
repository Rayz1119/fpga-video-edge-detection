`include"param.v"
module imag_process(
    input clk,
    input rst_n,
    input din_sop,
    input din_eop,
    input din_vld,
    input [15:0] din,
    output dout_sop,
    output dout_eop,
    output dout_vld,
    output [15:0] dout
);

wire gray_sop, gray_eop, gray_vld;
wire [7:0] gray;
wire gray_din_sop, gray_din_eop, gray_din_vld;
wire [7:0] gray_din;
wire binary_sop, binary_eop, binary_vld;
wire binary;
wire sobel, sobel_sop, sobel_eop, sobel_vld;

rgb2gray u_gray(
    .clk(clk),
    .rst_n(rst_n),
    .din_sop(din_sop),
    .din_eop(din_eop),
    .din_vld(din_vld),
    .din(din),
    .dout_sop(gray_sop),
    .dout_eop(gray_eop),
    .dout_vld(gray_vld),
    .dout(gray)
);

`ifdef ENABLE_GAUSS
    wire gs_dout_sop, gs_dout_eop, gs_dout_vld;
    wire [7:0] gs_dout;

    gauss_filter u_guass (
        .clk(clk),
        .rst_n(rst_n),
        .din_sop(gray_sop),
        .din_eop(gray_eop),
        .din_vld(gray_vld),
        .din(gray),
        .dout_sop(gs_dout_sop),
        .dout_eop(gs_dout_eop),
        .dout_vld(gs_dout_vld),
        .dout(gs_dout)
    );
    assign gray_din_sop = gs_dout_sop;
    assign gray_din_eop = gs_dout_eop;
    assign gray_din_vld = gs_dout_vld;
    assign gray_din = gs_dout;
`else
    assign gray_din_sop = gray_sop;
    assign gray_din_eop = gray_eop;
    assign gray_din_vld = gray_vld;
    assign gray_din = gray;
`endif

gray2bin u_bin(
    .clk(clk),
    .rst_n(rst_n),
    .din_sop(gray_din_sop),
    .din_eop(gray_din_eop),
    .din_vld(gray_din_vld),
    .din(gray_din),
    .dout_sop(binary_sop),
    .dout_eop(binary_eop),
    .dout_vld(binary_vld),
    .dout(binary)
);

sobel u_sobel(
    .clk(clk),
    .rst_n(rst_n),
    .din(binary),
    .din_sop(binary_sop),
    .din_eop(binary_eop),
    .din_vld(binary_vld),
    .dout(sobel),
    .dout_sop(sobel_sop),
    .dout_eop(sobel_eop),
    .dout_vld(sobel_vld)
);

assign dout_sop = sobel_sop;
assign dout_eop = sobel_eop;
assign dout_vld = sobel_vld;
assign dout = {16{sobel}};

endmodule