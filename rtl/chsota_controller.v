`timescale 1ns / 1ps

module chsota_controller #(
    parameter NUM_ACCELERATORS = 3,
    parameter ADDR_WIDTH       = 12,
    parameter DATA_WIDTH       = 32,
    parameter OWNER_WIDTH      = 2,
    parameter SAFE_GAP         = 4,
    parameter ID_WIDTH         = (NUM_ACCELERATORS <= 1) ? 1 :
                                 $clog2(NUM_ACCELERATORS),
    parameter LENGTH_WIDTH     = ADDR_WIDTH + 1
)(
    input wire clk,
    input wire reset,

    // =========================================================
    // SCRUB
    // =========================================================

    input wire scrub_start,

    input wire [ADDR_WIDTH-1:0]
        scrub_start_addr,

    input wire [LENGTH_WIDTH-1:0]
        scrub_length,

    output wire scrub_busy,
    output wire scrub_done,

    // =========================================================
    // ACCELERATOR WRITE
    // =========================================================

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

    // =========================================================
    // REMAPPING
    // =========================================================

    input wire [NUM_ACCELERATORS-1:0]
        remap_enable,

    input wire [NUM_ACCELERATORS*ADDR_WIDTH-1:0]
        remap_base_addr_bus,

    output wire [ADDR_WIDTH-1:0]
        effective_write_addr,

    // =========================================================
    // OWNERSHIP
    // =========================================================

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

    // =========================================================
    // METADATA
    // =========================================================

    input wire metadata_read_enable,

    input wire [ADDR_WIDTH-1:0]
        metadata_read_addr,

    output wire [OWNER_WIDTH-1:0]
        metadata_read_owner,

    // =========================================================
    // MEMORY READ
    // =========================================================

    input wire memory_read_enable,

    input wire [ADDR_WIDTH-1:0]
        memory_read_addr,

    output wire [DATA_WIDTH-1:0]
        memory_read_data,

    // =========================================================
    // CTHR
    // =========================================================

    output wire continue_mode,
    output wire merge_mode,
    output wire fence_mode,

    output wire scrub_hold
);


    // =========================================================
    // INTERNAL ARBITER SIGNALS
    // =========================================================

    wire arbiter_write_valid;

    wire [ADDR_WIDTH-1:0]
        selected_write_addr;

    wire [DATA_WIDTH-1:0]
        selected_write_data;


    // =========================================================
    // MULTI-ACCELERATOR ARBITER
    //
    // The accelerators are NOT modified.
    //
    // Their existing write requests enter here and the arbiter
    // selects one BRAM write per cycle.
    //
    // Importantly, an accelerator does NOT have to wait for the
    // scrub engine to finish before continuing computation.
    // =========================================================

    chsota_multi_accel_arbiter #(
        .NUM_ACCELERATORS(NUM_ACCELERATORS),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH)
    )
    u_arbiter (
        .clk(clk),
        .reset(reset),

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

        .write_valid(
            arbiter_write_valid
        ),

        .selected_accelerator(
            selected_accelerator
        ),

        .selected_write_addr(
            selected_write_addr
        ),

        .selected_write_data(
            selected_write_data
        )
    );


    // =========================================================
    // SELECTIVE SCRUB ENGINE
    // =========================================================

    wire scrub_write_enable;

    wire [ADDR_WIDTH-1:0]
        scrub_addr;

    wire [DATA_WIDTH-1:0]
        scrub_data;


    chsota_sse #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .LENGTH_WIDTH(LENGTH_WIDTH)
    )
    u_sse (
        .clk(clk),
        .reset(reset),

        .start(
            scrub_start
        ),

        .start_addr(
            scrub_start_addr
        ),

        .length(
            scrub_length
        ),

        .scrub_hold(
            scrub_hold
        ),

        .scrub_write_enable(
            scrub_write_enable
        ),

        .scrub_addr(
            scrub_addr
        ),

        .scrub_data(
            scrub_data
        ),

        .busy(
            scrub_busy
        ),

        .done(
            scrub_done
        )
    );


    // =========================================================
    // ADDRESS REMAPPING
    // =========================================================

    wire [
        NUM_ACCELERATORS*ADDR_WIDTH-1:0
    ]
        remapped_addr_bus;


    genvar g;

    generate

        for (
            g = 0;
            g < NUM_ACCELERATORS;
            g = g + 1
        ) begin : REMAP_GEN

            chsota_remapper #(
                .ADDR_WIDTH(ADDR_WIDTH)
            )
            u_remapper (
                .input_addr(
                    accelerator_write_addr_bus[
                        g*ADDR_WIDTH +: ADDR_WIDTH
                    ]
                ),

                .base_addr(
                    remap_base_addr_bus[
                        g*ADDR_WIDTH +: ADDR_WIDTH
                    ]
                ),

                .enable(
                    remap_enable[g]
                ),

                .remapped_addr(
                    remapped_addr_bus[
                        g*ADDR_WIDTH +: ADDR_WIDTH
                    ]
                )
            );

        end

    endgenerate;


    // =========================================================
    // EFFECTIVE ACCELERATOR WRITE ADDRESS
    // =========================================================

    reg [ADDR_WIDTH-1:0]
        effective_write_addr_reg;


    always @(*) begin

        effective_write_addr_reg =
            selected_write_addr;

        if (arbiter_write_valid) begin

            if (
                remap_enable[selected_accelerator]
            ) begin

                effective_write_addr_reg =
                    remapped_addr_bus[
                        selected_accelerator*ADDR_WIDTH
                        +: ADDR_WIDTH
                    ];

            end

        end

    end


    assign effective_write_addr =
        effective_write_addr_reg;


    // =========================================================
    // CTHR
    //
    // CTHR classifies the relationship between the current
    // scrub address and accelerator write address.
    //
    // CONTINUE:
    //     Address separation is safe.
    //
    // FENCE:
    //     Addresses are too close.
    //
    // MERGE:
    //     Both operations target the same address.
    //
    // CTHR does NOT stop accelerator computation.
    // It only determines how the shared BRAM write conflict
    // must be handled.
    // =========================================================

    chsota_cthr #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .SAFE_GAP(SAFE_GAP)
    )
    u_cthr (
        .enable(
            scrub_busy &&
            scrub_write_enable &&
            arbiter_write_valid
        ),

        .scrub_ptr(
            scrub_addr
        ),

        .write_ptr(
            effective_write_addr_reg
        ),

        .continue_mode(
            continue_mode
        ),

        .merge_mode(
            merge_mode
        ),

        .fence_mode(
            fence_mode
        )
    );


    // =========================================================
    // SCRUB HOLD
    //
    // IMPORTANT:
    //
    // The shared BRAM has a single write path.
    //
    // If the accelerator is writing during the exact cycle in
    // which SSE wants to write a scrub word, SSE MUST HOLD.
    //
    // Otherwise the scrub counter would advance without the
    // corresponding BRAM word actually being scrubbed.
    //
    // The accelerator continues running; only the scrub write
    // waits for the next BRAM write opportunity.
    //
    // Therefore:
    //
    //       accelerator computation
    //              |
    //              +----------------------+
    //                                     |
    //       selective scrub -------------+--> interleaved BRAM
    //
    // rather than:
    //
    //       accelerator
    //              |
    //              v
    //       full scrub
    //              |
    //              v
    //       next accelerator
    // =========================================================

    assign scrub_hold =
        scrub_busy &&
        scrub_write_enable &&
        arbiter_write_valid;


    // =========================================================
    // OWNERSHIP TRANSITION MANAGER
    //
    // Ownership transition is independent of scrub completion.
    //
    // This is required for the overlap mechanism:
    //
    //     accelerator completes
    //            |
    //            +----> next accelerator starts
    //            |
    //            +----> ownership request
    //            |
    //            +----> selective scrub
    // =========================================================

    wire otm_metadata_update_valid;

    wire [ADDR_WIDTH-1:0]
        otm_metadata_update_addr;

    wire [OWNER_WIDTH-1:0]
        otm_metadata_update_owner;


    chsota_otm #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .OWNER_WIDTH(OWNER_WIDTH)
    )
    u_otm (
        .clk(clk),
        .reset(reset),

        .transition_req(
            ownership_request
        ),

        .request_addr(
            ownership_request_addr
        ),

        .requested_owner(
            requested_owner
        ),

        .current_owner(
            current_owner
        ),

        .memory_available(
            memory_available
        ),

        .cthr_request(),
        .cthr_addr(),
        .cthr_current_owner(),
        .cthr_requested_owner(),

        .ownership_grant(
            ownership_grant
        ),

        .granted_owner(
            granted_owner
        ),

        .transition_active(),
        .transition_done(),

        .metadata_update_valid(
            otm_metadata_update_valid
        ),

        .metadata_update_addr(
            otm_metadata_update_addr
        ),

        .metadata_update_owner(
            otm_metadata_update_owner
        )
    );


    // =========================================================
    // OWNERSHIP METADATA TABLE
    // =========================================================

    chsota_omt #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .OWNER_WIDTH(OWNER_WIDTH)
    )
    u_omt (
        .clk(clk),
        .reset(reset),

        .write_enable(
            otm_metadata_update_valid
        ),

        .write_addr(
            otm_metadata_update_addr
        ),

        .write_owner(
            otm_metadata_update_owner
        ),

        .read_enable(
            metadata_read_enable
        ),

        .read_addr(
            metadata_read_addr
        ),

        .read_owner(
            metadata_read_owner
        )
    );


    // =========================================================
    // SHARED BRAM WRITE ARBITRATION
    //
    // Accelerator writes have priority when both accelerator
    // and scrub request the single BRAM write port.
    //
    // SSE is held during this cycle, so no scrub word is lost.
    //
    // On the following cycle SSE continues from the same
    // address.
    // =========================================================

    reg memory_write_enable;

    reg [ADDR_WIDTH-1:0]
        memory_write_addr;

    reg [DATA_WIDTH-1:0]
        memory_write_data;


    always @(*) begin

        memory_write_enable =
            1'b0;

        memory_write_addr =
            {ADDR_WIDTH{1'b0}};

        memory_write_data =
            {DATA_WIDTH{1'b0}};


        // =====================================================
        // ACCELERATOR WRITE
        // =====================================================

        if (arbiter_write_valid) begin

            memory_write_enable =
                1'b1;

            memory_write_addr =
                effective_write_addr_reg;

            memory_write_data =
                selected_write_data;

        end

        // =====================================================
        // SCRUB WRITE
        // =====================================================

        else if (scrub_write_enable) begin

            memory_write_enable =
                1'b1;

            memory_write_addr =
                scrub_addr;

            memory_write_data =
                scrub_data;

        end

    end


    // =========================================================
    // SHARED BRAM
    // =========================================================

    chsota_shared_bram #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    )
    u_shared_bram (
        .clk(clk),

        .reset(reset),

        .write_enable(
            memory_write_enable
        ),

        .write_addr(
            memory_write_addr
        ),

        .write_data(
            memory_write_data
        ),

        .read_enable(
            memory_read_enable
        ),

        .read_addr(
            memory_read_addr
        ),

        .read_data(
            memory_read_data
        )
    );

endmodule