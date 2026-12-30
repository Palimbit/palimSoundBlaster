// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (c) 2026 rtzor (Palimbit).
// The boot configuration crossing of sb_mister_pcs86. The menu changes in the
// last service clock of the machine reset. For SETTLE_NS after a change, each
// wire into the first flop shows either its old or its new value, at random.
// The card must end every reset with exactly the configuration requested.
// The card, the OPL2 and the speaker mixer are empty modules with the ports
// that this crossing uses.
`timescale 1ns/1ps
module sb_mister_configuration_tb;
    parameter real SETTLE_NS=59.0;
    reg service_clk=0,sound_clk=0;
    always #17.778 service_clk=~service_clk;
    // Not a multiple of the service clock, so that every phase occurs.
    initial begin #3;forever #10.0013 sound_clk=~sound_clk;end
    reg power_n=0,machine_n=0;
    reg [4:0] requested=0;
    sb_mister_pcs86 dut(.service_clk(service_clk),.sound_clk(sound_clk),.power_reset_n(power_n),.machine_reset_n(machine_n),
        .requested_card(requested[4:3]),.requested_bank(requested[2]),.requested_cms(requested[1]),.requested_gameport(requested[0]),
        .card_volume(2'd0),.speaker_volume(2'd0),.ioctl_download(1'b0),.ioctl_wr(1'b0),
        .req_valid(1'b0),.device_valid(1'b0),.next_ready(1'b1),.next_rsp(1'b0),.speaker_bit(1'b0));
    reg [4:0] previous=0,current=0,mix;
    realtime changed=0,released=0;
    integer mixed=0,wrong=0,n;
    always @(dut.boot_configuration)begin changed=$realtime;previous=current;current=dut.boot_configuration;end
    always @(posedge sound_clk)if($realtime-changed<SETTLE_NS)begin
        mix=$random;mix=(current&mix)|(previous&~mix);
        #0.1;dut.configuration_meta=mix;if(mix!=current)mixed=mixed+1;
    end
    // A release close to the clock edge may be seen one clock later.
    always @(posedge sound_clk)if(machine_n && $realtime-released<2.0 && ($random&1))begin #0.1;dut.bus_sync[0]=0;end
    initial begin
        #200;power_n=1;#500;
        for(n=0;n<10000;n=n+1)begin
            @(posedge service_clk);#1;machine_n=0;repeat(6)@(posedge service_clk);#1;
            requested=$random;@(posedge service_clk);#0.2;machine_n=1;released=$realtime;
            @(posedge dut.sound_bus_n);@(posedge sound_clk);#1;
            if(dut.card.taken!==requested)wrong=wrong+1;
            repeat(3)@(posedge sound_clk);
        end
        if(wrong!=0 || mixed==0)$display("FAIL configuration crossing: %0d of %0d resets took a mixed value",wrong,n);
        else $display("PASS configuration crossing: %0d resets, %0d mixed samples in the first flop, none taken",n,mixed);
        $finish;
    end
endmodule
module cpu_pcs86_adlib_byte #(parameter CLOCK_HZ=0)(input clk,reset_n,enabled,input [1:0] volume,
    input req_valid,req_io,req_write,req_inta,input [19:0] req_addr,input [7:0] req_data,
    output req_ready,rsp_valid,rsp_error,output [7:0] rsp_data,output next_valid,
    input next_ready,next_rsp,next_error,input [7:0] next_data,output signed [15:0] pcm,output pcm_valid);
endmodule
module sb_cms_pair(input clk,reset_n,enabled,input [1:0] write_strobe,input a0,input [7:0] data,
    output signed [15:0] chip0_left,chip0_right,chip1_left,chip1_right,output clock_enable);
endmodule
module pcs86_audio_mix(input clk,reset_n,speaker_bit,input [1:0] speaker_volume,input signed [15:0] adlib_pcm,output signed [15:0] pcm);
endmodule
module sb_card_production #(parameter INTEL_RAM=0,COMPACT_PCM=0,ECONOMY=0)(
    input clk,reset_n,cold_reset,input [1:0] requested_card,input requested_bank,cms_enabled,gameport_enabled,
    output [1:0] active_card,output active_bank,configuration_pending,
    input load_start,load_bank,load_write,load_finish,load_abort,input [12:0] load_addr,input [7:0] load_data,input [31:0] load_expected_crc32,
    output busy,load_error,output [1:0] bank_valid,output [12:0] bytes_loaded,
    input [15:0] io_base,io_addr,input io_read,io_write,input [7:0] io_wdata,output io_selected,output [7:0] io_rdata,
    output dma_req,irq,input dma_ack,dma_from_device,input [7:0] dma_data,output [7:0] dma_rdata,
    input [7:0] adc_sample,input midi_rx,output midi_tx,output [7:0] dac_raw,output dac_mute,mailbox_overrun,
    input [3:0] buttons_n,axis_connected,input [95:0] axis_ticks,
    output opl_read,opl_write,opl_a0,input [7:0] opl_rdata,output [1:0] cms_write,output cms_a0,output [7:0] sound_wdata,
    input signed [31:0] opl_volts,cms_left_volts,cms_right_volts,input [1:0] volume_setting,
    output audio_valid,audio_clipped,audio_fault,intermediate_clip,output signed [15:0] audio_left,audio_right,output [7:0] audio_frame,output [7:0] audio_source_tag);
    // As the card: the selection is taken while the cold reset lasts.
    reg [4:0] taken=0;
    always @(posedge clk)if(!reset_n)taken<=0;
        else if(cold_reset)taken<={requested_card,requested_bank,cms_enabled,gameport_enabled};
    assign active_card=taken[4:3];
endmodule
