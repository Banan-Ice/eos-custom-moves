CalculateRangeTiles:
    ; --------------------------------------------------------------------------
    ; Precomputes the yellow highlight eligibility for SelectTileInRange.
    ; Fixed 32x64 map-space bitmap: 2048 bits = 256 bytes.
    ; Index = (Y << 5) | X 
    ; bit = 1 << (index & 7).
    ;
    ; r0: move user entity pointer
    ; r1: Fixed origin position pointer (int16 X, int16 Y)
    ; r2: Maximum square range (>= 0)
    ; r3: Pointer to 256-byte [output] buffer
    ;
    ; [Output]: buffer bits set only for in-range, valid, highlightable tiles.
    ; --------------------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#0xC  
        mov r4,r0                  ; User
        mov r5,r1                  ; Origin
        mov r6,r2                  ; Range
        mov r7,r3                  ; Bitmap buffer

        cmp r7,#0
        beq @@done

        ; Clear entire bitmap, including any leftover bits from prior moves.
        mov r0,#0
        mov r1,#0
    @@clear:
        str r0,[r7,r1]
        add r1,r1,#4
        cmp r1,#0x100
        blt @@clear

        cmp r4,#0
        beq @@done
        cmp r5,#0
        beq @@done
        cmp r6,#0
        blt @@done

        ; Range >= 64 covers the entire 32x64 coordinate space.
        ; Clamp to avoid overflow in the rectangle-bound arithmetic.
        cmp r6,#64
        movgt r6,#64

        ldrsh r0,[r5]              ; Origin X
        sub r1,r0,r6               ; xmin = originX - range
        cmp r1,#2
        movlt r1,#2
        str r1,[sp,#4]             ; xmin
        add r10,r0,r6              ; xmax = originX + range
        cmp r10,#31
        movgt r10,#31              ; xmax

        ldrsh r0,[r5,#2]           ; Origin Y
        sub r9,r0,r6               ; ymin = originY - range
        cmp r9,#2
        movlt r9,#2                ; ymin / current Y
        add r11,r0,r6              ; ymax = originY + range
        cmp r11,#55
        movgt r11,#55              ; ymax

        ldr r0,[sp,#4]
        cmp r0,r10
        bgt @@done
        cmp r9,r11
        bgt @@done

    @@next_row:
        ldr r8,[sp,#4]             ; Reset X to xmin for every row
    @@next_tile:
        strh r8,[sp]               ; Temporary candidate.X
        strh r9,[sp,#2]            ; Temporary candidate.Y

        mov r0,r4                  ; Real user
        mov r1,sp                  ; Candidate position
        mov r2,#0                  ; Ignore monster occupancy
        mov r3,#1                  ; Allow cutting corners
        bl CanForceMoveToTile
        cmp r0,#2                  ; values >=2 valid
        blt @@skip_tile

        ; Mark one bit for map tile (X,Y).
        add r0,r8,r9,lsl #5        ; index = Y*32 + X
        and r1,r0,#7               ; Bit index within the byte
        mov r0,r0,lsr #3           ; Byte index
        mov r2,#1
        mov r2,r2,lsl r1
        ldrb r3,[r7,r0]
        orr r3,r3,r2
        strb r3,[r7,r0]

    @@skip_tile:
        add r8,r8,#1
        cmp r8,r10
        ble @@next_tile
        add r9,r9,#1
        cmp r9,r11
        ble @@next_row

    @@done:
        add sp,sp,#0xC
        pop {r4-r11,pc}
.pool


IsRangeTileCached:
    ; --------------------------------------------------------------------------
    ; r0: Pointer to 256-byte bitmap
    ; r1: Pointer to one candidate position (signed int16 X/Y)
    ;
    ; returns r0: 1 (yellow)  
    ;             0 (not yellow)
    ; --------------------------------------------------------------------------

        cmp r0,#0
        beq @@not_eligible
        cmp r1,#0
        beq @@not_eligible
        ldrsh r2,[r1]
        cmp r2,#2
        blt @@not_eligible
        cmp r2,#31
        bgt @@not_eligible
        ldrsh r3,[r1,#2]
        cmp r3,#2
        blt @@not_eligible
        cmp r3,#55
        bgt @@not_eligible

        ; Calcul bit position
        add r2,r2,r3,lsl #5        ; index = Y*32 + X
        and r3,r2,#7               ; bit within byte
        mov r2,r2,lsr #3           ; byte offset
        ldrb r0,[r0,r2]
        mov r0,r0,lsr r3
        and r0,r0,#1
        bx lr

    @@not_eligible:
        mov r0,#0
        bx lr
.pool