;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DrawTileGrid
    .definelabel DrawTileGrid, 0x02337FF8
.endif
.ifndef HideTileGrid
    .definelabel HideTileGrid, 0x0233836C
.endif
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef WriteGridSubtile
    .definelabel WriteGridSubtile, 0x020520C4
.endif
.ifndef CommitGridSubtiles
    .definelabel CommitGridSubtiles, 0x02052198
.endif

HighlightTiles:
    ; ------------------------------------------------------------------------------
    ; Draw multiple independent highlighted dungeon positions in one pass.
    ; Later entries override earlier entries if positions overlap.
    ;
    ; The native DrawTileGrid resets/initializes the background, then this helper
    ; draws each requested 3x3 graphic tile using native subtile writes.
    ;
    ; HighlightTiles:
    ;   r0 = packed position array ({int16 x, int16 y}, 4 bytes per entry)
    ;   r1 = color byte array (0=yellow, 1=red)
    ;   r2 = number of positions (0=hide grid)
    ; ------------------------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#0x24 

        mov r4,r0
        str r1,[sp,#0x1C]
        str r2,[sp,#0x18]
        mov r0,#0
        str r0,[sp]

        cmp r2,#0
        beq @@clear

        ; Initialize the overlay with native DrawTileGrid. Its single-tile
        ; mode clears the rest of the visible grid. We then overwrite ALL
        ; requested positions (including index 0) using their own colors.
        ; This avoids modifying the native yellow/red patterns in RAM.
        mov r0,r4                  ; First position (initialization only)
        mov r1,#0                  ; Direction unused in single-tile mode
        mov r2,#1                  ; Single-tile native grid mode
        mov r3,#1                  ; Enable grid overlay
        bl DrawTileGrid

        ldr r0,=DUNGEON_PTR
        ldr r5,[r0]
        cmp r5,#0
        beq @@done

        ; The engine's camera scroll is expressed in pixels. Map it to the
        ; same 8-pixel BG subtiles used by native DrawTileGrid.
        add r0,r5,#0x1A000
        add r0,r0,#0x200
        ldrsh r10,[r0,#0x24]  ; dungeon+0x1A224: scroll X
        ldrsh r11,[r0,#0x26]  ; dungeon+0x1A226: scroll Y
        mov r10,r10,asr #3
        mov r11,r11,asr #3

        ; Native lookup tables: map a scrolling BG subtile to its dungeon
        ; tile coordinate and 0..2 offset within the 3x3 graphic tile.
        ; 0x02353964 = dungeon tile coordinates
        ; 0x023537A8 = offset (0..2) inside its 3x3 graphical pattern
        ldr r0,=0x02353964     ; Dungeon tile coordinate lookup
        ldr r1,=0x023537A8     ; 3x3 subtile offset lookup

        add r2,r10,#0x1E
        mov r2,r2,lsl #1
        ldrsh r6,[r0,r2]       ; First visible dungeon tile X
        ldrsh r8,[r1,r2]       ; First visible subtile offset X

        add r2,r11,#0x1E
        mov r2,r2,lsl #1
        ldrsh r7,[r0,r2]       ; First visible dungeon tile Y
        ldrsh r9,[r1,r2]       ; First visible subtile offset Y

        ; Work with the dungeon graphic patterns at offsets:
        ; Yellow = dungeon+0x1213E; Red = dungeon+0x12150.
        add r5,r5,#0x12000
        mov r0,#0
        str r0,[sp,#4]        ; Draw every entry, including the first

    @@next_tile:
        ldr r0,[sp,#4]
        ldr r1,[sp,#0x18]
        cmp r0,r1
        bge @@flush

        ldr r1,[sp,#0x1C]
        ldrb r1,[r1,r0]        ; Color: 0 yellow / nonzero red
        cmp r1,#0
        add r3,r5,#0x150      ; Red = dungeon+0x12150
        subeq r3,r3,#0x12     ; Yellow = dungeon+0x1213E
        str r3,[sp,#0x20]

        ; Compute top-left background subtile relative to the viewport.
        add r3,r4,r0,lsl #2
        ldrsh r1,[r3]          ; Dungeon X
        ldrsh r2,[r3,#2]      ; Dungeon Y
        sub r1,r1,r6
        add r1,r1,r1,lsl #1   ; 3 subtiles per dungeon tile
        sub r1,r1,r8
        str r1,[sp,#0x10]
        sub r2,r2,r7
        add r2,r2,r2,lsl #1
        sub r2,r2,r9
        str r2,[sp,#0x14]

        mov r0,#0
        str r0,[sp,#8]

    @@next_row:
        ldr r0,[sp,#8]
        cmp r0,#3
        bge @@advance_tile
        mov r0,#0
        str r0,[sp,#0xC]

    @@next_column:
        ldr r0,[sp,#0xC]
        cmp r0,#3
        bge @@advance_row

        ; Restrict writes to the native 33x25 subtile viewport.
        ldr r1,[sp,#0x10]
        add r1,r1,r0
        cmp r1,#0
        blt @@advance_column
        cmp r1,#33
        bge @@advance_column

        ldr r2,[sp,#0x14]
        ldr r3,[sp,#8]
        add r2,r2,r3
        cmp r2,#0
        blt @@advance_column
        cmp r2,#25
        bge @@advance_column

        ; WriteGridSubtile(screenX,screenY,patternHalfword,0,0)
        ; r2 is passed untouched to FUN_0200B3FC, which writes the halfword.
        add r0,r10,r1
        and r0,r0,#0x3F
        add r1,r11,r2
        and r1,r1,#0x1F
        ldr r2,[sp,#8]
        add r2,r2,r2,lsl #1
        ldr r3,[sp,#0xC]
        add r2,r2,r3
        ldr r3,[sp,#0x20]
        add r3,r3,r2,lsl #1
        ldrh r2,[r3]
        mov r3,#0
        bl WriteGridSubtile

    @@advance_column:
        ldr r0,[sp,#0xC]
        add r0,r0,#1
        str r0,[sp,#0xC]
        b @@next_column

    @@advance_row:
        ldr r0,[sp,#8]
        add r0,r0,#1
        str r0,[sp,#8]
        b @@next_row

    @@advance_tile:
        ldr r0,[sp,#4]
        add r0,r0,#1
        str r0,[sp,#4]
        b @@next_tile

    @@flush:
        ; Matches the native finalization call at DrawTileGrid+0x34C.
        mov r0,#0
        mov r1,#0
        bl CommitGridSubtiles
        b @@done

    @@clear:
        bl HideTileGrid

    @@done:
        add sp,sp,#0x24
        pop {r4-r11,pc}

.pool

HighlightTile:
    ; ------------------------------------------------------------------------------
    ; one-position wrapper around HighlightTiles
    ;   r0 = pointer to one packed position
    ;   r1 = color (0=yellow, 1=red)
    ; ------------------------------------------------------------------------------

        push {r1,lr}
        mov r1,sp 
        mov r2,#1
        bl HighlightTiles
        pop {r1,pc}

HideTile:
    ; ------------------------------------------------------------------------------
    ; no args; hide all highlights.
    ; ------------------------------------------------------------------------------

        b HideTileGrid
.pool