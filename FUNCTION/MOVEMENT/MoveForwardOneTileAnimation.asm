;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif
.ifndef ChangeMonsterAnimation
    .definelabel ChangeMonsterAnimation, 0x23053D4
.endif
.ifndef IncrementEntityPixelPosXY
    .definelabel IncrementEntityPixelPosXY, 0x22E23D0
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x22EA990
.endif

MoveForwardOneTileAnimation:
    ;-----------------------------------------------------------------
    ; Animates an entity walking one tile forward over configurable frames.
    ; Does not update logical tile coordinates.
    ;
    ; r0: Entity pointer
    ; r1: Duration in frames (3, 6, 12, 24; otherwise defaults to 12)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        mov r4,r0

        ; Select duration and power-of-two graphical step.
        ; 6144 units/tile: 3*2048 = 6*1024 = 12*512 = 24*256.
        mov r6,#12                 ; Default duration
        mov r3,#9                  ; Default graphical step (512/frame)
        cmp r1,#3
        moveq r6,#3
        moveq r3,#11               ; 2048/frame
        cmp r1,#6
        moveq r6,#6
        moveq r3,#10               ; 1024/frame
        cmp r1,#24
        moveq r6,#24
        moveq r3,#8                ; 256/frame

        ; Get facing direction
        ldr r0,[r4,#0xB4]
        ldrb r5,[r0,#0x4C]

        ; Get graphical X/Y offsets
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r5,lsl #2

        ldrsh r7,[r0]
        ldrsh r8,[r0,#0x2]

        ; Convert to graphical units
        mov r7,r7,lsl r3
        mov r8,r8,lsl r3

        ; Start walking animation
        mov r0,r4
        mov r1,#0
        mov r2,r5
        bl ChangeMonsterAnimation

    @@walk_loop:
        ; Increment graphical position
        mov r0,r4
        mov r1,r7
        mov r2,r8
        bl IncrementEntityPixelPosXY

        ; Advance one frame
        mov r0,#0
        bl AdvanceFrame

        ; Next frame
        subs r6,r6,#1
        bne @@walk_loop

        ; Return to idle animation
        mov r0,r4
        mov r1,#7
        mov r2,r5
        bl ChangeMonsterAnimation

        pop {r4-r8,pc}