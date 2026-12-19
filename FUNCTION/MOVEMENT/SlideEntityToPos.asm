;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x022EA990
.endif
.ifndef MoveMonsterToPos
    .definelabel MoveMonsterToPos, 0x022F8FFC
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x022E2380
.endif

SlideEntityToPos:
    ;-----------------------------------------------------------------
    ; Interpolate an entity's 24.8 pixel position toward a dungeon tile.
    ;
    ; r0 = entity pointer
    ; r1 = destination {int16 x, int16 y} pointer
    ; r2 = duration: 0 (instant) or 1,2,4,8,16,32,64,128,256 frames
    ;                Unsupported duration falls back to instant movement.
    ; r3 = mode:
    ;      0 = CAMERA COPY: interpolate logical XY; set final XY directly
    ;      1 = REAL MONSTER: keep logical XY unchanged while animating;
    ;          call MoveMonsterToPos ONCE at the end (r3=0, keep history)
    ;
    ; r0 return: 1 = success, 0 = invalid input
    ;
    ; IMPORTANT: In real-monster mode, the caller must validate the
    ; destination before calling. This function does not check terrain.
    ;-----------------------------------------------------------------

        push {r4-r11,lr}
        sub sp,sp,#0x24 

        cmp r0,#0
        beq @@fail
        cmp r1,#0
        beq @@fail

        mov r4,r0                      ; Entity
        mov r5,r3                      ; Mode: 0 camera copy / nonzero real
        mov r6,r1                      ; Destination pointer
        mov r7,r2                      ; Number of frames

        ; Save the entity's CURRENT logical position and pixel position.
        ldr r0,[r4,#4]
        str r0,[sp,#0x00]             ; Start logical XY (packed)
        ldr r0,[r4,#0x0C]
        str r0,[sp,#0x04]             ; Start pixel X (24.8)
        ldr r0,[r4,#0x10]
        str r0,[sp,#0x08]             ; Start pixel Y (24.8)
        ldr r0,[r6]
        str r0,[sp,#0x0C]             ; Final logical XY (packed)

        ; Exact native graphical destination:
        ; pixelX = (24*x + 12) << 8, pixelY = (24*y + 16) << 8.
        ldrsh r0,[r6]
        add r0,r0,r0,lsl #1
        mov r0,r0,lsl #3
        add r0,r0,#12
        mov r0,r0,lsl #8
        ldr r1,[sp,#0x04]
        sub r0,r0,r1
        str r0,[sp,#0x10]             ; Delta pixel X

        ldrsh r0,[r6,#2]
        add r0,r0,r0,lsl #1
        mov r0,r0,lsl #3
        add r0,r0,#16
        mov r0,r0,lsl #8
        ldr r1,[sp,#0x08]
        sub r0,r0,r1
        str r0,[sp,#0x14]             ; Delta pixel Y

        ; Logical deltas are used ONLY for the camera-copy mode.
        cmp r5,#0
        bne @@check_duration
        ldrsh r0,[r6]
        ldrsh r1,[sp,#0x00]
        sub r0,r0,r1
        str r0,[sp,#0x18]             ; Delta logical X
        ldrsh r0,[r6,#2]
        ldrsh r1,[sp,#0x02]
        sub r0,r0,r1
        str r0,[sp,#0x1C]             ; Delta logical Y

    @@check_duration:
        cmp r7,#0
        ble @@finish
        cmp r7,#256
        bgt @@finish
        sub r0,r7,#1
        tst r7,r0                      ; Power of two?
        bne @@finish
        ldr r0,[sp,#0x10]
        ldr r1,[sp,#0x14]
        orrs r0,r0,r1
        beq @@finish                   ; Pixel position already matches

        clz r8,r7
        rsb r8,r8,#31                  ; log2(duration)
        mov r10,#1                     ; Current frame 1..duration

    @@slide_frame:
        ; A fake camera entity can update its logical XY every frame.
        ; A real monster must not pass through intermediate dungeon tiles.
        cmp r5,#0
        bne @@slide_pixels

        ldr r0,[sp,#0x18]
        mul r1,r0,r10
        cmp r1,#0
        rsblt r1,r1,#0
        mov r1,r1,asr r8
        rsblt r1,r1,#0
        ldrsh r0,[sp,#0x00]
        add r1,r1,r0
        strh r1,[r4,#4]

        ldr r0,[sp,#0x1C]
        mul r1,r0,r10
        cmp r1,#0
        rsblt r1,r1,#0
        mov r1,r1,asr r8
        rsblt r1,r1,#0
        ldrsh r0,[sp,#0x02]
        add r1,r1,r0
        strh r1,[r4,#6]

    @@slide_pixels:
        ; Absolute interpolation from the original point (no drift).
        ldr r0,[sp,#0x10]
        mul r1,r0,r10
        mov r1,r1,asr r8
        ldr r0,[sp,#0x04]
        add r1,r1,r0
        str r1,[r4,#0x0C]

        ldr r0,[sp,#0x14]
        mul r1,r0,r10
        mov r1,r1,asr r8
        ldr r0,[sp,#0x08]
        add r1,r1,r0
        str r1,[r4,#0x10]

        mov r0,#0
        bl AdvanceFrame

        add r10,r10,#1
        cmp r10,r7
        ble @@slide_frame

    @@finish:
        cmp r5,#0
        bne @@finish_real

        ; Camera copy: set exact final XY/pixels directly.
        ldr r0,[sp,#0x0C]
        str r0,[r4,#4]
        ldr r0,[sp,#0x04]
        ldr r1,[sp,#0x10]
        add r0,r0,r1
        str r0,[r4,#0x0C]
        ldr r0,[sp,#0x08]
        ldr r1,[sp,#0x14]
        add r0,r0,r1
        str r0,[r4,#0x10]
        b @@success

    @@finish_real:
        ; Real monster: commit the warp ONCE (history/occupancy handled
        ; by the native function), then snap to exact native pixel coords.
        mov r0,r4
        ldrsh r1,[sp,#0x0C]
        ldrsh r2,[sp,#0x0E]
        mov r3,#0                      ; Do NOT reset previous positions
        bl MoveMonsterToPos
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos

    @@success:
        mov r0,#1
        b @@done

    @@fail:
        mov r0,#0

    @@done:
        add sp,sp,#0x24
        pop {r4-r11,pc}

.pool