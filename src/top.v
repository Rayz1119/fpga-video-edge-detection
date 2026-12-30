`include "param.v"
module top(
    input clk,
    input rst_n,
    input cmos_vsync, cmos_pclk, cmos_href,
    input [7:0] cmos_din,
    output cmos_xclk, cmos_pwdn, cmos_reset, cmos_scl,
    inout cmos_sda,
    output sdram_clk, sdram_cke, sdram_csn, sdram_rasn, sdram_casn, sdram_wen,
    output [1:0] sdram_bank,
    output [12:0] sdram_addr,
    inout [15:0] sdram_dq,
    output [1:0] sdram_dqm,
    output [15:0] vga_rgb,
    output vga_hsync, vga_vsync
);

wire cfg_done, clk_cmos, pixel_vld, pixel_sop, pixel_eop;
wire [15:0] pixel;
wire mem_din_sop, mem_din_eop, mem_din_vld;
wire [15:0] mem_din;
wire clk_100m, clk_100m_s, clk_vga, pclk, rd_req;
wire [15:0] dout;
wire dout_vld;
wire sys_rst_n;

assign sys_rst_n = rst_n & cfg_done;
assign cmos_xclk = clk_cmos;
assign sdram_clk = clk_100m_s;

pll0 u_pll0(
    .areset (~rst_n), .inclk0 (clk),
    .c0 (clk_cmos), .c1 (clk_vga)
);

pll1 u_pll1(
    .areset (~rst_n), .inclk0 (clk),
    .c0 (clk_100m), .c1 (clk_100m_s), .locked ()
);

iobuf u_iobuf(
    .datain (cmos_pclk), .dataout (pclk)
);

cmos_top u_cmos(
    .clk (clk), .rst_n (rst_n), .scl (cmos_scl),
    .sda (cmos_sda), .pwdn (cmos_pwdn), .reset (cmos_reset),
    .cfg_done(cfg_done)
);

capture u_capture(
    .clk (pclk), .rst_n (rst_n), .vsync (cmos_vsync),
    .href (cmos_href), .din (cmos_din), .enable (cfg_done),
    .dout (pixel), .dout_vld(pixel_vld), .dout_sop(pixel_sop), .dout_eop(pixel_eop)
);

`ifdef ENABLE_IMAG_PROCESS
    wire ip_dout_sop, ip_dout_eop, ip_dout_vld;
    wire [15:0] ip_dout;

    imag_process u_ip(
        .clk(pclk), .rst_n(rst_n),
        .din_sop(pixel_sop), .din_eop(pixel_eop), .din_vld(pixel_vld),
        .din(pixel), .dout_sop(ip_dout_sop), .dout_eop(ip_dout_eop),
        .dout_vld(ip_dout_vld), .dout(ip_dout)
    );

    assign mem_din = ip_dout;
    assign mem_din_vld = ip_dout_vld;
    assign mem_din_sop = ip_dout_sop;
    assign mem_din_eop = ip_dout_eop;
`else
    assign mem_din = pixel;
    assign mem_din_vld = pixel_vld;
    assign mem_din_sop = pixel_sop;
    assign mem_din_eop = pixel_eop;
`endif

sdram_controller u_meme_controller(
    .clk(clk_100m), .clk_in(pclk), .clk_out(clk_vga), .rst_n(rst_n),
    .din(mem_din), .din_vld(mem_din_vld), .din_sop(mem_din_sop), .din_eop(mem_din_eop),
    .rd_req(rd_req), .dout(dout), .dout_vld(dout_vld),
    .cke(sdram_cke), .csn(sdram_csn), .rasn(sdram_rasn), .casn(sdram_casn), .wen(sdram_wen),
    .bank(sdram_bank), .addr(sdram_addr), .dq(sdram_dq), .dqm(sdram_dqm)
);

vga_interface u_vga(
    .clk(clk_vga), .rst_n(sys_rst_n), .din(dout), .din_vld(dout_vld),
    .rdy(rd_req), .vga_rgb(vga_rgb), .vga_hsync(vga_hsync), .vga_vsync(vga_vsync)
);

endmodule