;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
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
.ifndef DIRECTIONS_XY
    .definelabel DIRECTIONS_XY, 0x2352328
.endif

PushEntityOneTileAnimation:
    ;-----------------------------------------------------------------
    ; Animates a monster being pushed one tile over configurable frames.
    ; The target faces opposite the direction of movement.
    ;
    ; r0: Target entity pointer
    ; r1: Push direction (0..7)
    ; r2: Duration in frames (3, 6, 12, 24; otherwise defaults to 6)
    ;
    ; return: none
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                  ; Target
        and r5,r1,#7               ; Push direction

        ; Select duration and power-of-two graphical step.
        ; 6144 units/tile: 3*2048 = 6*1024 = 12*512 = 24*256.
        mov r8,#6                   ; Default duration
        mov r3,#10                  ; Default step
        cmp r2,#3
        moveq r8,#3
        moveq r3,#11                ; 2048 / frame
        cmp r2,#12
        moveq r8,#12
        moveq r3,#9                 ; 512 / frame
        cmp r2,#24
        moveq r8,#24
        moveq r3,#8                 ; 256 / frame

        ; Read signed direction vector and scale to selected step
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r5,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl r3            ; Graphical X increment / frame
        mov r7,r7,lsl r3            ; Graphical Y increment / frame

        ; Target faces opposite the push direction while moving backwards
        mov r0,r4
        add r1,r5,#4
        and r1,r1,#7
        bl MakeMonsterIdleInDirection

        mov r0,r4
        mov r1,#6                   ; Hurt animation ID
        add r2,r5,#4
        and r2,r2,#7
        bl ChangeMonsterAnimation

    @@walk_loop:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY

        mov r0,#0
        bl AdvanceFrame

        subs r8,r8,#1
        bne @@walk_loop

        ; Commit logical movement AFTER the selected graphical frames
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

.pool