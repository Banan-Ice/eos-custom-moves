;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif

GetTileTerrainInfo:
    ;-----------------------------------------------------------------
    ; Reads dungeon tile terrain information in a single lookup.
    ; Does NOT check passability or monster occupancy.
    ;
    ; r0: Position pointer (X/Y signed 16-bit each)
    ;
    ; return:
    ;   r0 = Tile pointer, or 0 if invalid
    ;   r1 = Terrain type (0=wall, 1=normal, 2=secondary, 3=chasm)
    ;   r2 = Raw terrain_flags (bit 4 = impassable wall)
    ;        r1/r2 are 0 when r0 is invalid
    ;-----------------------------------------------------------------

        cmp r0,#0
        beq @@invalid

        push {lr}
        sub sp,sp,#4                  ; Keep 8-byte stack alignment

        mov r2,r0
        ldrsh r0,[r2]                 ; X
        ldrsh r1,[r2,#2]              ; Y
        bl GetTileSafe
        cmp r0,#0
        beq @@invalid_stacked

        ldrh r2,[r0]                  ; terrain_flags
        and r1,r2,#3                  ; terrain_type
        b @@end

    @@invalid_stacked:
        mov r1,#0
        mov r2,#0
    @@end:
        add sp,sp,#4
        pop {pc}

    @@invalid:
        mov r1,#0
        mov r2,#0
        bx lr

.pool
