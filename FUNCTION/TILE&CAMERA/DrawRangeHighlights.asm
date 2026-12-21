;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DUNGEON_PTR
    .definelabel DUNGEON_PTR, 0x02354138
.endif
.ifndef CommitGridSubtiles
    .definelabel CommitGridSubtiles, 0x02052198
.endif

DrawRangeHighlights:
    ; --------------------------------------------------------------------------
    ; Full repaint. 
    ; Called at startup or on the existing >1-subtile scrolling safety fallback.
    ; 
    ; r0: cursor position 
    ; r1: cached eligibility bitmap
    ; --------------------------------------------------------------------------

        mvn r2,#1                    ; X mode r2 = -2: paint every column
        mov r3,r2                    ; Y mode r3 = -2: paint every row
        b DrawRangeHighlightsCore
.pool


DrawRangeHighlightsScrolled:
    ; --------------------------------------------------------------------------
    ; Repaint only the new viewport edges after a camera subtile scroll.
    ;
    ; r0: cursor position 
    ; r1: cached eligibility bitmap
    ; r2: OLD packed camera scroll (two signed 16-bit subtile coords)
    ; r3: NEW packed camera scroll (two signed 16-bit subtile coords)
    ;
    ; Fallback to full repaint if either axis moves >1 subtile at a time.
    ; --------------------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4  
        mov r4,r0                   ; Cursor
        mov r5,r1                   ; Bitmap

        ; Calcul scroll Coord
        mov r0,r2,lsl #16
        mov r0,r0,asr #16           ; Old X (signed)
        mov r1,r3,lsl #16
        mov r1,r1,asr #16           ; New X (signed)
        sub r6,r1,r0                ; dX, in 8px BG subtiles
        mov r0,r2,asr #16           ; Old Y (signed)
        mov r1,r3,asr #16           ; New Y (signed)
        sub r7,r1,r0                ; dY

        cmp r6,#1
        bgt @@full
        cmn r6,#1
        blt @@full                  ; dX < -1
        cmp r7,#1
        bgt @@full
        cmn r7,#1
        blt @@full                  ; dY < -1

        orrs r0,r6,r7
        beq @@done                  ; No change: nothing to redraw
        mov r0,r4
        mov r1,r5
        mov r2,r6                   ; -1 left, 0 none, +1 right
        mov r3,r7                   ; -1 top,  0 none, +1 bottom
        bl DrawRangeHighlightsCore
        b @@done

    @@full:
        mov r0,r4
        mov r1,r5
        bl DrawRangeHighlights

    @@done:
        add sp,sp,#4
        pop {r4-r7,pc}
.pool


DrawRangeHighlightsCore:
    ; --------------------------------------------------------------------------
    ; Shared viewport painter.
    ; Incremental repaint iterates directly over the selected column/row
    ;
    ; r0: Cursor position      
    ; r1: Eligibility bitmap
    ; r2: X mode (-2 full) 
    ;            (-1 / 0 / +1 edge direction)
    ; r3: Y mode (-2 full)
    ;            (-1 / 0 / +1 edge direction)
    ;
    ; The selected tile touching the exposed 8px edge is:
    ;    left X = 0, right X = 10 if X offset=0, otherwise 11
    ;    top Y  = 0, bottom Y = 8
    ; Mode -1 after normalization means no band on that axis.
    ; Mode -2 means full viewport repaint.
    ; --------------------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#0x34          

        mov r6,r0                   ; Cursor
        mov r7,r1                   ; Bitmap
        str r2,[sp,#0x24]           ; Requested X direction
        str r3,[sp,#0x28]           ; Requested Y direction

        mov r0,sp
        bl InitHighlightRenderContext
        cmp r0,#0
        beq @@done

        ; Convert scroll direction to the index of the dungeon tile touching
        ; the newly uncovered BG subtile. Leave -2=full untouched.
        ldr r0,[sp,#0x24]
        cmn r0,#1
        moveq r0,#0                 ; Leftmost dungeon tile
        beq @@save_xband
        cmp r0,#0
        mvneq r0,#0                 ; No X strip = -1
        beq @@save_xband
        cmp r0,#1
        bne @@save_xband            ; -2 = full
        ldr r1,[sp,#0x08]           ; Native X offset (0..2)
        cmp r1,#0
        moveq r0,#10                ; Screen subtile 32 belongs to X index 10
        movne r0,#11                ; Or X index 11 when offset > 0
    @@save_xband:
        str r0,[sp,#0x24]

        ldr r0,[sp,#0x28]
        cmn r0,#1
        moveq r0,#0                 ; Topmost dungeon tile
        beq @@save_yband
        cmp r0,#0
        mvneq r0,#0                 ; No Y strip = -1
        beq @@save_yband
        cmp r0,#1
        moveq r0,#8                 ; Bottom BG subtile 24 = row 8
    @@save_yband:
        str r0,[sp,#0x28]

        ldr r8,[sp]                 ; First visible dungeon X
        ldr r9,[sp,#4]              ; First visible dungeon Y
        ldrsh r4,[r6]               ; Cursor X
        ldrsh r5,[r6,#2]            ; Cursor Y

        ; Traverse only the tiles that will actually be painted.
        ; If there is no X strip, the Y strip is a SINGLE row.
        ldr r0,[sp,#0x24]           ; Normalized X band (-2 full,-1 none)
        cmn r0,#1
        bne @@all_rows
        ldr r0,[sp,#0x28]           ; Normalized Y band
        cmp r0,#0
        blt @@all_rows               ; Guard unused/invalid mode pairs
        add r10,r9,r0                ; Start directly on the selected row
        add r0,r10,#1
        str r0,[sp,#0x30]           ; Exclusive row end
        b @@next_row

    @@all_rows:
        mov r10,r9
        add r0,r9,#9
        str r0,[sp,#0x30]           ; 9 visible dungeon rows

    @@next_row:
        ldr r0,[sp,#0x30]
        cmp r10,r0
        bge @@flush

        ; Full redraw OR this is the incoming Y strip: all 12 columns.
        ldr r0,[sp,#0x28]
        cmn r0,#2                   ; -2 = entire viewport
        beq @@whole_row
        sub r1,r10,r9
        cmp r1,r0
        beq @@whole_row

        ; Not the Y strip: draw only the incoming X column.
        ldr r0,[sp,#0x24]
        cmn r0,#1                   ; -1 = no X strip
        beq @@advance_row
        add r11,r8,r0               ; Start directly on X band
        add r0,r11,#1
        str r0,[sp,#0x2C]           ; Exclusive column end (one tile)
        b @@draw_tile

    @@whole_row:
        mov r11,r8
        add r0,r8,#12
        str r0,[sp,#0x2C]           ; Exclusive column end (12 tiles)

    @@draw_tile:
        strh r11,[sp,#0x20]
        strh r10,[sp,#0x22]

        ; Red cursor always wins, even over a blocked/transparent cached tile.
        cmp r11,r4
        bne @@check_cache
        cmp r10,r5
        moveq r2,#1                 ; Red
        beq @@paint

    @@check_cache:
        mov r0,r7
        add r1,sp,#0x20
        bl IsRangeTileCached
        cmp r0,#0
        moveq r2,#2                 ; Transparent/erase
        movne r2,#0                 ; Yellow

    @@paint:
        mov r0,sp
        add r1,sp,#0x20
        bl WriteHighlightTile

    @@advance_column:
        add r11,r11,#1
        ldr r0,[sp,#0x2C]          ; Column limit: 1 tile or 12 tiles
        cmp r11,r0
        blt @@draw_tile

    @@advance_row:
        add r10,r10,#1
        b @@next_row

    @@flush:
        mov r0,#0
        mov r1,#0
        bl CommitGridSubtiles       ; EXACTLY one commit per nonempty redraw

    @@done:
        add sp,sp,#0x34
        pop {r4-r11,pc}
.pool


DrawRangeCursorChange:
    ; --------------------------------------------------------------------------
    ; Only refresh the two positions affected by a cursor movement.
    ; The viewport's entering strips were already painted during the slide.
    ;
    ; r0: OLD packed cursor XY position
    ; r1: NEW packed cursor XY position
    ; r2: cached eligibility bitmap*
    ;
    ; OLD: yellow if eligible, otherwise transparent.
    ; NEW: always red, even on blocked terrain.
    ; --------------------------------------------------------------------------

        push {r4-r7,lr}    
        sub sp,sp,#0x24        
        mov r4,r0                   ; Old cursor
        mov r5,r1                   ; New cursor
        mov r6,r2                   ; Eligibility bitmap

        mov r0,sp
        bl InitHighlightRenderContext
        cmp r0,#0
        beq @@done

        ; Restore the old cursor's cached yellow/transparent color.
        mov r0,r6
        mov r1,r4
        bl IsRangeTileCached
        cmp r0,#0
        moveq r2,#2                 ; Invalid case: clear the old red
        movne r2,#0                 ; Valid case: restore yellow
        mov r0,sp                   ; Render context*
        mov r1,r4                   ; Old position*
        bl WriteHighlightTile

        ; Draw the new cursor red, independently of eligibility.
        mov r0,sp
        mov r1,r5
        mov r2,#1                   ; Red
        bl WriteHighlightTile

        ; One commit for BOTH cursor updates.
        mov r0,#0
        mov r1,#0
        bl CommitGridSubtiles

    @@done:
        add sp,sp,#0x24
        pop {r4-r7,pc}
.pool

GetRangeViewportKey:
    ;-----------------------------------------------------------------
    ; r0: Packed camera scroll measured in 8-pixel BG subtiles.
    ;-----------------------------------------------------------------

        ldr r0,=DUNGEON_PTR
        ldr r0,[r0]
        cmp r0,#0
        mvneq r0,#0
        bxeq lr
        add r0,r0,#0x1A000
        add r0,r0,#0x200
        ldrsh r1,[r0,#0x24]
        ldrsh r2,[r0,#0x26]
        mov r1,r1,asr #3
        mov r2,r2,asr #3
        mov r1,r1,lsl #16
        mov r1,r1,lsr #16
        orr r0,r1,r2,lsl #16
        bx lr
.pool