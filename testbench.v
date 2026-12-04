`timescale 1ns/1ps
module tb_pipeline #(parameter W=8, D=8);
    reg clk=0, rst=1, start=0, ready=0;
    reg [W-1:0] data=0;
    wire accept, valid;
    wire [W-1:0] result;
    pipeline_top #(.DATA_WIDTH(W), .DEPTH(D)) dut(
        .clk(clk), .rst(rst), .in_data(data), .start(start),
        .fifo_in_ready(accept), .out_data(result), .out_valid(valid), .out_ready(ready));
    always #5 clk=~clk;

    integer sent=0, received=0, cycles=0, full_seen=0;
    reg held=0;
    reg [W-1:0] held_data;
    function [W-1:0] stimulus(input integer n);
        stimulus = n*13+7;
    endfunction
    function [W-1:0] lookup(input [W-1:0] value);
        lookup = ((value % D)+1)*10;
    endfunction
    always @(posedge clk) begin
        if (rst) begin
            sent=0; received=0; held=0;
        end else begin
            if (held && (valid !== 1 || held_data !== result))
                $fatal(1,"stalled output changed");
            if (start && !accept) full_seen=1;
            if (valid && ready) begin
                if (received >= sent || result !== lookup(stimulus(received)))
                    $fatal(1,"word %d mismatch: %d",received,result);
                received=received+1;
            end
            if (start && accept) sent=sent+1;
            held=valid && !ready;
            held_data=result;
        end
    end
    initial begin
        repeat(3) @(negedge clk);
        rst=0;
        // Fill with address zero, then hold a distinguishable stalled result.
        start=1; data=0;
        repeat(2*D+8) @(negedge clk);
        if (!full_seen || valid !== 1 || result !== lookup(0))
            $fatal(1,"pipeline did not fill with a stalled output");

        // Assert reset with both sides requesting a transfer.
        rst=1; ready=1;
        #1;
        if (accept !== 0 || valid !== 0)
            $fatal(1,"handshake asserted during reset");
        @(negedge clk);
        start=0; rst=0;
        repeat(4) begin
            @(negedge clk);
            if (valid !== 0 || accept !== 1 || sent != 0 || received != 0)
                $fatal(1,"pre-reset traffic survived");
        end

        while(received<512 && cycles<4000) begin
            start=(sent<512);
            data=stimulus(sent);
            ready=(cycles%41 >= 17);
            cycles=cycles+1;
            @(negedge clk);
        end
        if (received!=512 || sent!=512 || valid!==0) $fatal(1,"drain/count failed");
        $display("PASS W=%d D=%d, 512 ordered transfers with stalls and reset",W,D);
        $finish;
    end
endmodule
