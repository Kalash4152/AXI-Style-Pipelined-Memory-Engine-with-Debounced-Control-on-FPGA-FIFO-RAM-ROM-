`timescale 1ns/1ps
module tb_latency;
    reg clk = 0, rst = 1, start = 0;
    reg [7:0] data = 0;
    wire accept, valid;
    wire [7:0] result;
    pipeline_top dut(.clk(clk), .rst(rst), .in_data(data), .start(start),
        .fifo_in_ready(accept), .out_data(result), .out_valid(valid), .out_ready(1'b1));
    always #5 clk = ~clk;
    integer cycle, sent = 0, received = 0;
    integer accepted_at [0:31];
    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        for (cycle = 0; cycle < 40; cycle = cycle + 1) begin
            start = sent < 32;
            data = 8'hD0 + sent;
            @(posedge clk);
            if (start && accept) begin
                accepted_at[sent] = cycle;
                sent = sent + 1;
            end
            if (valid === 1'b1) begin
                if (received >= sent || cycle - accepted_at[received] != 3 ||
                    result !== (10 * ((received % 8) + 1)))
                    $fatal(1, "cycle %0d result %0d index %0d", cycle, result, received);
                received = received + 1;
            end
            @(negedge clk);
        end
        if (sent != 32 || received != 32) $fatal(1, "transaction count");
        $display("PASS all 32 transfers retired exactly three clocks after acceptance");
        $finish;
    end
endmodule
