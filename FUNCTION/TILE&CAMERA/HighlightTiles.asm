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
    ; --------------------------------------------------------------------------
    ; Draws highlighted dungeon tiles with optional BG initialization.
    ; Later entries override earlier entries if positions overlap.
    ;
    ; r0: Packed XY position array
    ; r1: Color byte array (0 = yellow, 1 = red, 2 = transparent/erase.)
    ; r2: Number of positions (0 = hide all highlights)
    ; r3: Initialize the grid (0 = no, nonzero = yes)
    ;
    ; Set r3 = 1 for the first draw. Use r3 = 0 for incremental updates
    ; so DrawTileGrid does not clear the existing highlight layer.
    ; --------------------------------------------------------------------------

        cmp r2,#0
        bne @@nonempty
        b HideTileGrid

    @@nonempty:
        push {r4-r8,lr}   
        sub sp,sp,#0x20     

        mov r4,r0                    ; Position array
        mov r5,r1                    ; Color array
        mov r6,r2                    ; Count
        mov r7,r3                    ; Init flag

        ; Calling DrawTileGrid here clears the existing overlay.
        ; Skip it on subsequent updates to avoid visible blinking.
        cmp r7,#0
        beq @@create_context
        mov r0,r4                    ; First position for native setup
        mov r1,#0                    ; Direction unused in single tile mode
        mov r2,#1                    ; Single-tile native setup
        mov r3,#1                    ; Enable BG layer
        bl DrawTileGrid

    @@create_context:
        mov r0,sp
        bl InitHighlightRenderContext
        cmp r0,#0
        beq @@done

        mov r8,#0
    @@next_tile:
        cmp r8,r6
        bge @@commit
        mov r0,sp                   ; Shared context
        add r1,r4,r8,lsl #2         ; Packed XY position
        ldrb r2,[r5,r8]             ; Color
        bl WriteHighlightTile
        add r8,r8,#1
        b @@next_tile

    @@commit:
        mov r0,#0
        mov r1,#0
        bl CommitGridSubtiles       ; Commit once per batch

    @@done:
        add sp,sp,#0x20
        pop {r4-r8,pc}
.pool


InitHighlightRenderContext:
    ; --------------------------------------------------------------------------
    ; r0: pointer to 0x20-byte output context
    ;
    ; returns r0 = 1 if dungeon exists
    ;              else 0
    ;
    ; Context (0x20 bytes; one per batch, always stack-local):
    ;   +0x00 first visible dungeon X      (signed 32-bit)
    ;   +0x04 first visible dungeon Y      (signed 32-bit)
    ;   +0x08 X sub-tile offset within 3x3
    ;   +0x0C Y sub-tile offset within 3x3
    ;   +0x10 camera scroll X / 8 pixels
    ;   +0x14 camera scroll Y / 8 pixels
    ;   +0x18 native yellow 3x3 pattern*
    ;   +0x1C native red 3x3 pattern*
    ; --------------------------------------------------------------------------

        push {r4-r5,lr}
        sub sp,sp,#4  
        mov r4,r0       ; context pointer

        ldr r0,=DUNGEON_PTR
        ldr r5,[r0]
        cmp r5,#0
        moveq r0,#0
        beq @@done

        ; Camera scroll conversion
        add r0,r5,#0x1A000
        add r0,r0,#0x200
        ldrsh r2,[r0,#0x24]
        mov r2,r2,asr #3
        str r2,[r4,#0x10]
        ldrsh r3,[r0,#0x26]
        mov r3,r3,asr #3
        str r3,[r4,#0x14]

        ; Native lookup tables: 8-pixel BG subtile -> dungeon tile and
        ; offset 0..2 within each dungeon tile's 3x3 graphic pattern.
        ldr r0,=0x02353964
        ldr r1,=0x023537A8
        add r2,r2,#0x1E
        mov r2,r2,lsl #1
        ldrsh r12,[r0,r2]
        str r12,[r4,#0x00]
        ldrsh r12,[r1,r2]
        str r12,[r4,#0x08]

        add r3,r3,#0x1E
        mov r3,r3,lsl #1
        ldrsh r12,[r0,r3]
        str r12,[r4,#0x04]
        ldrsh r12,[r1,r3]
        str r12,[r4,#0x0C]

        ; Native 3x3 patterns in the dungeon structure.
        add r5,r5,#0x12000
        add r0,r5,#0x150           ; Red
        sub r1,r0,#0x12            ; Yellow
        str r1,[r4,#0x18]
        str r0,[r4,#0x1C]
        mov r0,#1

    @@done:
        add sp,sp,#4
        pop {r4-r5,pc}
.pool


WriteHighlightTile:
    ; --------------------------------------------------------------------------
    ; Draw exactly one 3x3 pattern, clipped to 33x25 BG subtiles
    ; Does NOT commit: caller must call CommitGridSubtiles(0,0)
    ;
    ; r0: render context
    ; r1: position
    ; r2: color
    ; --------------------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#4                 ; [sp] = fifth native arg (group=0)
        mov r4,r0                    ; Render context*
        mov r0,#0
        str r0,[sp]

        ; Select 3x3 color pattern.
        cmp r2,#2
        ldreq r5,=highlight_blank_pattern
        beq @@pattern_ready
        ldr r5,[r4,#0x1C]           ; Default red
        cmp r2,#0
        ldreq r5,[r4,#0x18]         ; Yellow

    @@pattern_ready:
        ; Map dungeon XY to the first viewport subtile.
        ldrsh r0,[r1]
        ldrsh r1,[r1,#2]
        ldr r2,[r4,#0x00]
        sub r0,r0,r2
        add r0,r0,r0,lsl #1         ; Multiply by 3
        ldr r2,[r4,#0x08]
        sub r6,r0,r2                ; Screen-space subtile X
        ldr r2,[r4,#0x04]
        sub r1,r1,r2
        add r1,r1,r1,lsl #1
        ldr r2,[r4,#0x0C]
        sub r7,r1,r2                ; Screen-space subtile Y
        ldr r10,[r4,#0x10]          ; Camera BG scroll X / 8
        ldr r11,[r4,#0x14]          ; Camera BG scroll Y / 8

        mov r8,#0                   ; 3 rows
    @@next_row:
        cmp r8,#3
        bge @@done
        add r1,r7,r8
        cmp r1,#0
        blt @@advance_row
        cmp r1,#25
        bge @@advance_row

        mov r9,#0                   ; 3 columns
    @@next_column:
        cmp r9,#3
        bge @@advance_row
        add r0,r6,r9
        cmp r0,#0
        blt @@advance_column
        cmp r0,#33
        bge @@advance_column

        ; Convert screen subtiles to 64x32 BG circular tilemap coords.
        add r0,r10,r0
        and r0,r0,#0x3F
        add r1,r7,r8
        add r1,r11,r1
        and r1,r1,#0x1F
        add r2,r8,r8,lsl #1
        add r2,r2,r9
        add r2,r5,r2,lsl #1
        ldrh r2,[r2]
        mov r3,#0                   ; BG layer 0
        bl WriteGridSubtile         ; Fifth argument: [sp]=0

    @@advance_column:
        add r9,r9,#1
        b @@next_column
    @@advance_row:
        add r8,r8,#1
        b @@next_row

    @@done:
        add sp,sp,#4
        pop {r4-r11,pc}
.pool

;-----------------------------------------------------------------
; TRANSPARENT 3x3 PATTERN
;-----------------------------------------------------------------

.align 4
highlight_blank_pattern: 
    .dh 0,0,0
    .dh 0,0,0
    .dh 0,0,0
.align 4