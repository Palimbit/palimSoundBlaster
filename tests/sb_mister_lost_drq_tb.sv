// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit).
// A DMA cycle whose request the card withdraws before DACK reaches it.
// Real bus slave, clock crossing, endpoint and card bridge; the bench drives
// the MCU pins (P3.5 raises DRQ, P3.4 low enables it) and the host cycles.
`timescale 1ns/1ps
module sb_mister_lost_drq_tb;
    reg service_clk=0,sound_clk=0;
    always #17.778 service_clk=~service_clk;
    initial begin #3;forever #10 sound_clk=~sound_clk;end
    reg reset_n=0;
    reg req_valid=0,req_write=0;reg [19:0] req_addr=0;reg [7:0] req_data=0;
    wire req_ready,rsp_valid,rsp_error;wire [7:0] rsp_data;
    reg device_valid=0,device_write=0;reg [7:0] device_data=0;
    wire device_ready;wire [7:0] device_rdata;
    wire sv,sr,srv;wire [26:0] sd;wire [8:0] srd;
    wire dv,dr;wire [26:0] dd;wire [8:0] drd;
    sb_pcs86_bus slave(.clk(service_clk),.reset_n(reset_n),
        .req_valid(req_valid),.req_io(1'b1),.req_write(req_write),.req_inta(1'b0),.req_addr(req_addr),.req_data(req_data),
        .req_ready(req_ready),.rsp_valid(rsp_valid),.rsp_error(rsp_error),.rsp_data(rsp_data),
        .next_valid(),.next_ready(1'b1),.next_rsp(1'b0),.next_error(1'b0),.next_data(8'h00),
        .device_valid(device_valid),.device_write(device_write),.device_data(device_data),
        .device_ready(device_ready),.device_rdata(device_rdata),
        .command_valid(sv),.command_ready(sr),.command_data(sd),.response_valid(srv),.response_data(srd));
    sb_cdc_request #(.REQUEST_BITS(27),.RESPONSE_BITS(9)) crossing(
        .src_clk(service_clk),.src_reset_n(reset_n),.dst_clk(sound_clk),.dst_reset_n(reset_n),
        .src_valid(sv),.src_ready(sr),.src_data(sd),.src_response_valid(srv),.src_response(srd),
        .dst_valid(dv),.dst_ready(dr),.dst_data(dd),.dst_response(drd));
    wire [15:0] io_addr;wire io_read,io_write;wire [7:0] io_wdata,io_rdata;
    wire dma_req,dma_ack,dma_from_device;wire [7:0] dma_data,dma_rdata;wire fault;
    sb_mister_endpoint endpoint(.clk(sound_clk),.reset_n(reset_n),
        .command_valid(dv),.command_data(dd),.command_ready(dr),.response_data(drd),
        .io_addr(io_addr),.io_read(io_read),.io_write(io_write),.io_wdata(io_wdata),.io_rdata(io_rdata),
        .dma_req(dma_req),.dma_ack(dma_ack),.dma_from_device(dma_from_device),.dma_data(dma_data),.dma_rdata(dma_rdata),
        .opl_read(1'b0),.opl_write(1'b0),.opl_a0(1'b0),.opl_wdata(8'd0),.opl_rdata(),.opl_enabled(1'b0),
        .opl_req_valid(),.opl_req_write(),.opl_req_addr(),.opl_req_data(),
        .opl_req_ready(1'b1),.opl_rsp_valid(1'b0),.opl_rsp_error(1'b0),.opl_rsp_data(8'd0),.fault(fault));
    reg [7:0] p3=8'hcf;                 // DRQ enabled (P3.4 low), no request
    reg movx_read=0,movx_write=0;reg [7:0] movx_wdata=0;
    wire [7:0] movx_rdata,p2_in;wire mailbox_overrun;
    sb_card_bridge card(.clk(sound_clk),.reset_n(reset_n),.enabled(1'b1),.io_base(16'h220),.io_addr(io_addr),
        .io_read(io_read),.io_write(io_write),.io_wdata(io_wdata),.io_selected(),.io_rdata(io_rdata),.mcu_reset(),
        .p1_out(8'h80),.p2_out(8'hff),.p3_out(p3),.p2_in(p2_in),.mic_less_than_dac(1'b0),
        .movx_read(movx_read),.movx_write(movx_write),.movx_wdata(movx_wdata),.movx_rdata(movx_rdata),
        .dma_req(dma_req),.dma_ack(dma_ack),.dma_data(dma_data),.dma_from_device(dma_from_device),.dma_rdata(dma_rdata),
        .irq(),.pcm(),.pcm_valid(),.mailbox_overrun(mailbox_overrun));
    integer checks=0,acks=0;
    always @(posedge sound_clk)if(dma_ack)acks=acks+1;
    task check(input condition,input [8*60-1:0] message);begin
        checks=checks+1;if(!condition)begin $display("FAIL %0s endpoint state=%0d",message,endpoint.state);$fatal(1);end
    end endtask
    task port(input writing,input [15:0] address,input [7:0] data,output [7:0] result);integer n;begin
        @(negedge service_clk);req_valid=1;req_write=writing;req_addr={4'd0,address};req_data=data;n=0;#1;
        while(!req_ready&&n<200)begin @(negedge service_clk);#1;n=n+1;end
        check(n<200,"CPU access accepted");@(negedge service_clk);req_valid=0;n=0;
        while(!rsp_valid&&n<200)begin @(negedge service_clk);n=n+1;end
        check(n<200&&!rsp_error,"CPU access answered");result=rsp_data;@(negedge service_clk);
    end endtask
    // writing: memory to card, as the 8237 read transfer
    task dack(input to_card,input [7:0] data,output [7:0] result);integer n;begin
        @(negedge service_clk);device_valid=1;device_write=to_card;device_data=data;n=0;#1;
        while(!device_ready&&n<200)begin @(negedge service_clk);#1;n=n+1;end
        check(n<200,"DACK cycle ends");result=device_rdata;@(negedge service_clk);device_valid=0;@(negedge service_clk);
    end endtask
    task request;begin
        @(negedge sound_clk);p3[5]=0;repeat(2)@(negedge sound_clk);p3[5]=1;repeat(2)@(negedge sound_clk);
        check(dma_req,"card raises DRQ");
    end endtask
    task mcu_writes(input [7:0] data);begin
        @(negedge sound_clk);movx_wdata=data;movx_write=1;@(negedge sound_clk);movx_write=0;
    end endtask
    task dsp_reset;reg [7:0] ignored;begin port(1,16'h226,8'h01,ignored);port(1,16'h226,8'h00,ignored);end endtask
    reg [7:0] got;integer count;
    initial begin
        repeat(8)@(negedge service_clk);reset_n=1;repeat(8)@(negedge service_clk);dsp_reset;
        // both directions with the request held
        request;count=acks;dack(1,8'h5a,got);repeat(3)@(negedge sound_clk);
        check(acks==count+1&&!dma_req&&p2_in[7]&&movx_rdata==8'h5a,"byte to the card, DRQ released");
        @(negedge sound_clk);movx_read=1;@(negedge sound_clk);movx_read=0;
        mcu_writes(8'h3c);request;count=acks;dack(0,8'h00,got);repeat(3)@(negedge sound_clk);
        check(got==8'h3c&&acks==count+1&&!dma_req&&!p2_in[6],"byte from the card, DRQ released");
        // the host has seen DRQ; a DSP reset withdraws it; then DACK comes
        request;dsp_reset;check(!dma_req,"DSP reset withdraws DRQ");count=acks;
        mcu_writes(8'h77);
        dack(0,8'h00,got);check(got==8'hff&&acks==count&&p2_in[6],"read finds the bus undriven, mailbox kept");
        request;dsp_reset;count=acks;
        dack(1,8'ha5,got);repeat(3)@(negedge sound_clk);check(acks==count&&!p2_in[7],"written byte is lost");
        // DRQ falls while the command crosses to the card's clock
        request;fork dack(1,8'hc3,got);begin @(posedge dv);force card.drq_latch=1'b0;end join
        release card.drq_latch;check(acks==count,"no acknowledge after DRQ fell in the crossing");
        // the bus goes on, and so does DMA
        port(0,16'h22e,8'h00,got);check(got==8'h7f,"status port readable afterwards");
        dsp_reset;request;dack(1,8'h99,got);repeat(3)@(negedge sound_clk);
        check(acks==count+1&&movx_rdata==8'h99,"next DMA byte transferred");
        check(!fault&&!mailbox_overrun,"no fault");
        $display("PASS lost DRQ checks=%0d",checks);$finish;
    end
    initial begin #200000;$display("FAIL timeout");$fatal(1);end
endmodule
