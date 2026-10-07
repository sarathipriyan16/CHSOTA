`timescale 1ns / 1ps

module chsota_ip_top #(

    parameter integer NUM_ACCELERATORS = 3,
    parameter integer ADDR_WIDTH       = 12,
    parameter integer DATA_WIDTH       = 32,
    parameter integer OWNER_WIDTH      = 2,
    parameter integer SAFE_GAP         = 4,
    parameter integer ID_WIDTH         = 2

)(

    // ============================================================
    // CLOCK AND RESET
    // ============================================================

    input wire clk,
    input wire reset,

    // ============================================================
    // SECURE SCRUBBING INTERFACE
    // ============================================================

    input wire scrub_start,

    input wire [ADDR_WIDTH-1:0]
        scrub_start_addr,

    input wire [ADDR_WIDTH-1:0]
        scrub_length,

    output wire scrub_busy,

    output wire scrub_done,

    // ============================================================
    // MULTI-ACCELERATOR WRITE INTERFACE
    // ============================================================

    input wire [NUM_ACCELERATORS-1:0]
        accelerator_write_enable,

    input wire [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        accelerator_write_addr_bus,

    input wire [NUM_ACCELERATORS*DATA_WIDTH-1:0]
        accelerator_write_data_bus,

    output wire [NUM_ACCELERATORS-1:0]
        accelerator_grant,

    output wire [ID_WIDTH-1:0]
        selected_accelerator,

    // ============================================================
    // ADDRESS REMAPPING
    // ============================================================

    input wire [NUM_ACCELERATORS-1:0]
        remap_enable,

    input wire [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        remap_base_addr_bus,

    output wire [ADDR_WIDTH-1:0]
        effective_write_addr,

    // ============================================================
    // OWNERSHIP TRANSITION INTERFACE
    // ============================================================

    input wire ownership_request,

    input wire [ADDR_WIDTH-1:0]
        ownership_request_addr,

    input wire [OWNER_WIDTH-1:0]
        current_owner,

    input wire [OWNER_WIDTH-1:0]
        requested_owner,

    input wire memory_available,

    output wire ownership_grant,

    output wire [OWNER_WIDTH-1:0]
        granted_owner,

    // ============================================================
    // OWNERSHIP METADATA READ
    // ============================================================

    input wire metadata_read_enable,

    input wire [ADDR_WIDTH-1:0]
        metadata_read_addr,

    output wire [OWNER_WIDTH-1:0]
        metadata_read_owner,

    // ============================================================
    // SHARED MEMORY READ
    // ============================================================

    input wire memory_read_enable,

    input wire [ADDR_WIDTH-1:0]
        memory_read_addr,

    output wire [DATA_WIDTH-1:0]
        memory_read_data,

    // ============================================================
    // CHSOTA CTHR STATUS
    // ============================================================

    output wire continue_mode,

    output wire merge_mode,

    output wire fence_mode,

    output wire scrub_hold

);


    // ============================================================
    // INTERNAL CHSOTA CONTROLLER
    // ============================================================

    chsota_controller #(

        .NUM_ACCELERATORS(
            NUM_ACCELERATORS
        ),

        .ADDR_WIDTH(
            ADDR_WIDTH
        ),

        .DATA_WIDTH(
            DATA_WIDTH
        ),

        .OWNER_WIDTH(
            OWNER_WIDTH
        ),

        .SAFE_GAP(
            SAFE_GAP
        ),

        .ID_WIDTH(
            ID_WIDTH
        )

    )
    u_chsota_controller (

        // --------------------------------------------------------
        // CLOCK / RESET
        // --------------------------------------------------------

        .clk(
            clk
        ),

        .reset(
            reset
        ),

        // --------------------------------------------------------
        // SECURE SCRUBBING
        // --------------------------------------------------------

        .scrub_start(
            scrub_start
        ),

        .scrub_start_addr(
            scrub_start_addr
        ),

        .scrub_length(
            {{1{1'b0}}, scrub_length}
        ),

        .scrub_busy(
            scrub_busy
        ),

        .scrub_done(
            scrub_done
        ),

        // --------------------------------------------------------
        // ACCELERATOR WRITE INTERFACE
        // --------------------------------------------------------

        .accelerator_write_enable(
            accelerator_write_enable
        ),

        .accelerator_write_addr_bus(
            accelerator_write_addr_bus
        ),

        .accelerator_write_data_bus(
            accelerator_write_data_bus
        ),

        .accelerator_grant(
            accelerator_grant
        ),

        .selected_accelerator(
            selected_accelerator
        ),

        // --------------------------------------------------------
        // ADDRESS REMAPPING
        // --------------------------------------------------------

        .remap_enable(
            remap_enable
        ),

        .remap_base_addr_bus(
            remap_base_addr_bus
        ),

        .effective_write_addr(
            effective_write_addr
        ),

        // --------------------------------------------------------
        // OWNERSHIP
        // --------------------------------------------------------

        .ownership_request(
            ownership_request
        ),

        .ownership_request_addr(
            ownership_request_addr
        ),

        .current_owner(
            current_owner
        ),

        .requested_owner(
            requested_owner
        ),

        .memory_available(
            memory_available
        ),

        .ownership_grant(
            ownership_grant
        ),

        .granted_owner(
            granted_owner
        ),

        // --------------------------------------------------------
        // OWNERSHIP METADATA
        // --------------------------------------------------------

        .metadata_read_enable(
            metadata_read_enable
        ),

        .metadata_read_addr(
            metadata_read_addr
        ),

        .metadata_read_owner(
            metadata_read_owner
        ),

        // --------------------------------------------------------
        // SHARED MEMORY
        // --------------------------------------------------------

        .memory_read_enable(
            memory_read_enable
        ),

        .memory_read_addr(
            memory_read_addr
        ),

        .memory_read_data(
            memory_read_data
        ),

        // --------------------------------------------------------
        // CTHR STATUS
        // --------------------------------------------------------

        .continue_mode(
            continue_mode
        ),

        .merge_mode(
            merge_mode
        ),

        .fence_mode(
            fence_mode
        ),

        .scrub_hold(
            scrub_hold
        )

    );

endmodule