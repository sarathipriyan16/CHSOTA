`timescale 1ns / 1ps

module baseline_shared_bram #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 12
)(
    input wire                  clk,

    input wire                  write_enable,
    input wire [ADDR_WIDTH-1:0] write_addr,
    input wire [DATA_WIDTH-1:0] write_data,

    input wire                  read_enable,
    input wire [ADDR_WIDTH-1:0] read_addr,
    output wire [DATA_WIDTH-1:0] read_data
);

    localparam integer MEMORY_DEPTH = (1 << ADDR_WIDTH);
    localparam integer MEMORY_SIZE  = DATA_WIDTH * MEMORY_DEPTH;


    xpm_memory_sdpram #(

        .ADDR_WIDTH_A             (ADDR_WIDTH),
        .ADDR_WIDTH_B             (ADDR_WIDTH),

        .AUTO_SLEEP_TIME          (0),

        .BYTE_WRITE_WIDTH_A       (DATA_WIDTH),

        .CASCADE_HEIGHT           (0),

        .CLOCKING_MODE            ("common_clock"),

        .ECC_MODE                 ("no_ecc"),

        .MEMORY_INIT_FILE         ("none"),
        .MEMORY_INIT_PARAM        (""),

        .MEMORY_OPTIMIZATION      ("true"),

        .MEMORY_PRIMITIVE         ("block"),

        .MEMORY_SIZE              (MEMORY_SIZE),

        .MESSAGE_CONTROL          (0),

        .READ_DATA_WIDTH_B        (DATA_WIDTH),

        .READ_LATENCY_B           (1),

        .READ_RESET_VALUE_B       ("0"),

        .RST_MODE_A               ("SYNC"),
        .RST_MODE_B               ("SYNC"),

        .SIM_ASSERT_CHK            (0),

        .USE_EMBEDDED_CONSTRAINT  (0),

        .USE_MEM_INIT              (0),

        .WAKEUP_TIME              ("disable_sleep")

    ) u_shared_bram (

        // =====================================================
        // WRITE PORT
        // =====================================================

        .clka   (clk),

        .ena    (write_enable),
        .wea    (write_enable),
        .addra  (write_addr),
        .dina   (write_data),

        .injectsbiterra (1'b0),
        .injectdbiterra (1'b0),


        // =====================================================
        // READ PORT
        // =====================================================

        .clkb   (clk),

        .enb    (read_enable),
        .addrb  (read_addr),

        .doutb  (read_data),

        .regceb (read_enable),

        .rstb   (1'b0),

        .sleep  (1'b0),

        .sbiterrb (),
        .dbiterrb ()

    );

endmodule