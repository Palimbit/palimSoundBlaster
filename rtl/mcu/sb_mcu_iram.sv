// SPDX-License-Identifier: GPL-3.0-or-later
// Deterministic old-data register RAM, with cold clear and warm preservation.
module sb_mcu_iram(
    input wire clk,cold_reset_n,enable,
    input wire [6:0] address,
    input wire write_enable,
    input wire [7:0] data,
    output reg [7:0] q,
    output reg clearing
);
    // 128 bytes are small enough to use registers. This avoids the Cyclone IV
    // inferred dual-clock RAM read-during-write ambiguity seen in the prototype.
    (* ramstyle = "logic" *) reg [7:0] storage[0:127];
    reg [6:0] clear_address;
    always @(posedge clk) begin
        if(!cold_reset_n)begin
            clear_address<=0;clearing<=1;q<=0;
        end else if(clearing)begin
            storage[clear_address]<=0;
            q<=0;
            if(clear_address==127)clearing<=0;
            else clear_address<=clear_address+1'b1;
        end else if(enable)begin
            q<=storage[address];
            if(write_enable)storage[address]<=data;
        end
    end
endmodule
