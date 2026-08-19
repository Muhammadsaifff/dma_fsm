module dma_fsm_tb;

    reg clk;
    reg rst;
    reg start_transfer;
    reg [31:0] src_addr_init;
    reg [31:0] dst_addr_init;
    reg [31:0] length_init;
    reg bus_op_done;
    wire [31:0] current_src_addr;
    wire [31:0] current_dst_addr;
    wire bus_read_req;
    wire bus_write_req;
    wire transfer_done;
    wire transfer_active;
    reg [31:0] read_data_buffer;

    dma_fsm uut (
        .clk(clk),
        .rst(rst),
        .start_transfer(start_transfer),
        .src_addr_init(src_addr_init),
        .dst_addr_init(dst_addr_init),
        .length_init(length_init),
        .bus_op_done(bus_op_done),
        .current_src_addr(current_src_addr),
        .current_dst_addr(current_dst_addr),
        .bus_read_req(bus_read_req),
        .bus_write_req(bus_write_req),
        .transfer_done(transfer_done),
        .transfer_active(transfer_active),
        .read_data_buffer(read_data_buffer)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test sequence
    initial begin
        // Initialize
        rst = 0;
        start_transfer = 0;
        src_addr_init = 32'h00001000;
        dst_addr_init = 32'h00002000;
        length_init = 32'd4;
        bus_op_done = 0;
        read_data_buffer = 32'hA5A5A5A5;

        // Reset release
        #10 rst = 1;
        #10;

        // Test 1: Normal transfer of 4 words
        $display("Test 1: Normal transfer");
        start_transfer = 1;
        #10 start_transfer = 0;

        // Wait for READ state
        #10;
        // Simulate bus operation complete for read
        bus_op_done = 1;
        #10 bus_op_done = 0;

        // Wait for WRITE state
        #10;
        // Simulate bus operation complete for write
        bus_op_done = 1;
        #10 bus_op_done = 0;

        // Transfer should continue until done
        repeat(3) begin
            #10 bus_op_done = 1;
            #10 bus_op_done = 0;
            #10 bus_op_done = 1;
            #10 bus_op_done = 0;
        end

        #20;
        $display("Transfer done: %b", transfer_done);
        $display("Final source addr: %h", current_src_addr);
        $display("Final dest addr: %h", current_dst_addr);

        // Test 2: No transfer (length = 0)
        $display("\nTest 2: Zero length transfer");
        rst = 0;
        #10 rst = 1;
        length_init = 32'd0;
        start_transfer = 1;
        #10 start_transfer = 0;
        #20;
        $display("Transfer active: %b", transfer_active);
        $display("Transfer done: %b", transfer_done);

        // Test 3: Single word transfer
        $display("\nTest 3: Single word transfer");
        rst = 0;
        #10 rst = 1;
        length_init = 32'd1;
        start_transfer = 1;
        #10 start_transfer = 0;
        
        #10 bus_op_done = 1;
        #10 bus_op_done = 0;
        #10 bus_op_done = 1;
        #10 bus_op_done = 0;
        
        #20;
        $display("Transfer done: %b", transfer_done);
        $display("Source addr: %h", current_src_addr);
        $display("Dest addr: %h", current_dst_addr);

        #50;
        $finish;
    end

    // Monitor
    initial begin
        $monitor("Time=%0t, State=%b, ReadReq=%b, WriteReq=%b, Active=%b, Done=%b, Src=%h, Dst=%h",
                 $time, uut.state, bus_read_req, bus_write_req, transfer_active, transfer_done,
                 current_src_addr, current_dst_addr);
    end

endmodule
