`timescale 1ns / 1ps

module mimo_weight_buffer #(
    parameter NUM_ANTENNAS = 4,
    parameter NUM_BEAMS    = 4,
    parameter DATA_WIDTH   = 16
)(
    input wire clk,
    input wire rst_n,

    // Write interface
    input wire        write_enable,
    input wire [1:0]  write_beam,
    input wire [1:0]  write_antenna,
    input wire [31:0] write_data,

    // Synchronous read interface
    input wire [1:0] read_beam,
    input wire [1:0] read_antenna,

    output reg signed [DATA_WIDTH-1:0] read_real,
    output reg signed [DATA_WIDTH-1:0] read_imag
);

    // =========================================================
    // FLATTENED ADDRESS
    //
    // address = beam * NUM_ANTENNAS + antenna
    //
    // 4 beams × 4 antennas = 16 complex weights
    // =========================================================

    wire [3:0] read_address;
    wire [3:0] write_address;

    assign read_address =
        {read_beam, read_antenna};

    assign write_address =
        {write_beam, write_antenna};

    // =========================================================
    // BRAM-BACKED WEIGHT MEMORY
    // =========================================================

    (* ram_style = "block" *)
    reg [31:0] mem [0:(NUM_BEAMS*NUM_ANTENNAS)-1];

    integer i;

    always @(posedge clk) begin

        if (!rst_n) begin

            read_real <= 16'sd0;
            read_imag <= 16'sd0;

            for (i = 0;
                 i < NUM_BEAMS*NUM_ANTENNAS;
                 i = i + 1) begin

                mem[i] <= 32'd0;

            end

        end
        else begin

            // -------------------------------------------------
            // WRITE
            // -------------------------------------------------

            if (write_enable) begin
                mem[write_address] <= write_data;
            end

            // -------------------------------------------------
            // SYNCHRONOUS READ
            // -------------------------------------------------

            read_real <=
                $signed(mem[read_address][31:16]);

            read_imag <=
                $signed(mem[read_address][15:0]);

        end

    end

endmodule