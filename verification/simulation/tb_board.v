`timescale 1ns/1ps
module tb_board;
    reg clk=0, enter=0, reset=0;
    reg [3:0] sw=0;
    wire [7:0] led;
    always #5 clk=~clk;
    fpga_top dut(clk,{reset,enter},sw,led);
    defparam dut.u_btn_start.COUNT_MAX=3, dut.u_btn_rst.COUNT_MAX=3;
    task ticks(input integer n);
        repeat(n) @(negedge clk);
    endtask
    task button(input [3:0] value);
        begin
            sw=value; ticks(4);
            enter=1; ticks(1); enter=0; ticks(2); // contact bounce
            enter=1; ticks(45); enter=0; ticks(10);
        end
    endtask
    task check_led(input [7:0] expected);
        if (led !== expected) $fatal(1,"sw=%x expected LED=%h actual=%h",sw,expected,led);
    endtask
    integer i;
    initial begin
        ticks(5); reset=1; ticks(12); reset=0; ticks(12);
        check_led(0);
        for(i=0;i<16;i=i+1) begin
            button(i); check_led(10*((i%8)+1));
        end
        sw=0; reset=1; ticks(12); check_led(0);
        $display("PASS board input sequence, output readout, and reset");
        $finish;
    end
endmodule
