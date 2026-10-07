`timescale 1ns / 1ps

module baseline_arbiter #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 12
)(
    input wire                  clk,
    input wire                  rst_n,

    input wire                  accel0_write_enable,
    input wire [ADDR_WIDTH-1:0] accel0_write_addr,
    input wire [DATA_WIDTH-1:0] accel0_write_data,

    input wire                  accel1_write_enable,
    input wire [ADDR_WIDTH-1:0] accel1_write_addr,
    input wire [DATA_WIDTH-1:0] accel1_write_data,

    input wire                  accel2_write_enable,
    input wire [ADDR_WIDTH-1:0] accel2_write_addr,
    input wire [DATA_WIDTH-1:0] accel2_write_data,

    output reg                  memory_write_enable,
    output reg [ADDR_WIDTH-1:0] memory_write_addr,
    output reg [DATA_WIDTH-1:0] memory_write_data,

    output reg [31:0] arbitration_count,
    output reg [31:0] contention_count
);

    wire any_request;
    wire multiple_requests;

    assign any_request =
        accel0_write_enable |
        accel1_write_enable |
        accel2_write_enable;

    assign multiple_requests =
        (accel0_write_enable && accel1_write_enable) ||
        (accel0_write_enable && accel2_write_enable) ||
        (accel1_write_enable && accel2_write_enable);


    always @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            memory_write_enable <= 1'b0;
            memory_write_addr   <= {ADDR_WIDTH{1'b0}};
            memory_write_data   <= {DATA_WIDTH{1'b0}};

            arbitration_count   <= 32'd0;
            contention_count    <= 32'd0;

        end

        else begin

            memory_write_enable <= 1'b0;
            memory_write_addr   <= {ADDR_WIDTH{1'b0}};
            memory_write_data   <= {DATA_WIDTH{1'b0}};

            if (any_request)
                arbitration_count <= arbitration_count + 32'd1;

            if (multiple_requests)
                contention_count <= contention_count + 32'd1;


            // -------------------------------------------------
            // Fixed priority:
            //
            // ACCELERATOR 0 > ACCELERATOR 1 > ACCELERATOR 2
            // -------------------------------------------------

            if (accel0_write_enable) begin

                memory_write_enable <= 1'b1;
                memory_write_addr   <= accel0_write_addr;
                memory_write_data   <= accel0_write_data;

            end

            else if (accel1_write_enable) begin

                memory_write_enable <= 1'b1;
                memory_write_addr   <= accel1_write_addr;
                memory_write_data   <= accel1_write_data;

            end

            else if (accel2_write_enable) begin

                memory_write_enable <= 1'b1;
                memory_write_addr   <= accel2_write_addr;
                memory_write_data   <= accel2_write_data;

            end

        end

    end

endmodule