.ifndef ChangeMonsterAnimation
    .definelabel ChangeMonsterAnimation, 0x23053D4
.endif
.ifndef MakeMonsterIdleInDirection
    .definelabel MakeMonsterIdleInDirection, 0x2305528
.endif
.ifndef IncrementEntityPixelPosXY
    .definelabel IncrementEntityPixelPosXY, 0x22E23D0
.endif
.ifndef AdvanceFrame
    .definelabel AdvanceFrame, 0x22EA990
.endif
.ifndef MoveMonsterToPos
    .definelabel MoveMonsterToPos, 0x22F8FFC
.endif
.ifndef UpdateEntityPixelPos
    .definelabel UpdateEntityPixelPos, 0x22E2380
.endif
.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif

AnimatePushOneTile:
    ;-----------------------------------------------------------------
    ; Pushes one monster by exactly one tile (6-frame hurt animation)
    ; Caller MUST validate destination.
    ; The target faces opposite the direction of movement.
    ;
    ; r0: Target entity pointer
    ; r1: Push direction (0..7)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                  ; Target
        and r5,r1,#7               ; Push direction

        ; Read signed direction vector in graphical units (1024 / frame)
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r5,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl #10       ; Direction X * 1024 units/frame
        mov r7,r7,lsl #10       ; Direction Y * 1024 units/frame

        ; Target faces opposite the push direction while moving backwards
        add r8,r5,#4
        and r8,r8,#7

        mov r0,r4
        mov r1,r8
        bl MakeMonsterIdleInDirection

        mov r0,r4
        mov r1,#6                  ; Hurt animation
        mov r2,r8
        bl ChangeMonsterAnimation

        mov r8,#6
    @@walk_loop:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY

        mov r0,#0
        bl AdvanceFrame

        subs r8,r8,#1
        bne @@walk_loop

        ; Commit logical movement AFTER the 6 graphical frames
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r5,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        ldrsh r1,[r4,#0x4]
        ldrsh r2,[r4,#0x6]
        add r1,r1,r6
        add r2,r2,r7
        mov r0,r4
        mov r3,#0
        bl MoveMonsterToPos

        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos

        add r1,r5,#4
        and r1,r1,#7
        mov r0,r4
        bl MakeMonsterIdleInDirection

        pop {r4-r8,pc}