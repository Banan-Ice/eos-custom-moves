;-----------------------------------------------------------------
; NATIVE DEPENDENCIES
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif
    .ifndef CanMonsterMoveInDirection
        .definelabel CanMonsterMoveInDirection, 0x23018A4
    .endif
    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif
    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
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
    .ifndef MoveMonsterToPos
        .definelabel MoveMonsterToPos, 0x22F8FFC
    .endif
    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

;.include "lib/GetFrontTile.asm"
;.include "lib/CheckTileTriggers.asm"
;.include "lib/AnimatePushCollision.asm"
;.include "lib/DealCollisionDamage.asm"

TryPushEntityAndMoveToTile:
    ;-----------------------------------------------------------------
    ; Pushes the entity in front of the user one tile and moves the
    ; user into its former tile, both over 12 frames.
    ; If blocked, animate collision and deal 6.25% max HP damage to
    ; both target and blocking monster (when present).
    ;
    ; r0: Pusher entity pointer
    ; r1: Move pointer (for DealCollisionDamage)
    ;
    ; return:
    ;   r0 = 0: No target / invalid request
    ;   r0 = 1: Push succeeded; both entities moved
    ;   r0 = 2: Collision; neither entity moved
    ;-----------------------------------------------------------------

        push {r4-r8,r10-r11,lr}
        sub sp,sp,#0x10

        mov r4,r0                  ; Pusher
        mov r7,r1                  ; Move pointer
        cmp r4,#0
        beq @@fail

        ; Find the entity directly in front of the pusher
        mov r0,r4
        bl GetFrontTile
        str r0,[sp,#0x08]          ; Target's original X
        str r1,[sp,#0x0C]          ; Target's original Y
        bl GetTileSafe
        cmp r0,#0
        beq @@fail
        ldr r5,[r0,#0xC]
        cmp r5,#0
        beq @@fail
        cmp r5,r4
        beq @@fail

        ; Read pusher's facing direction
        ldr r0,[r4,#0xB4]
        ldrb r8,[r0,#0x4C]
        and r8,r8,#7

        ; Calculate target's next tile
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r8,lsl #2
        ldrsh r6,[r0]
        ldrsh r11,[r0,#2]

        ldrsh r0,[r5,#0x4]
        add r0,r0,r6
        str r0,[sp]                ; Destination X
        ldrsh r0,[r5,#0x6]
        add r0,r0,r11
        str r0,[sp,#0x04]          ; Destination Y

        ; Movement check for a normal push
        mov r0,r5
        mov r1,r8
        bl CanMonsterMoveInDirection
        cmp r0,#0
        beq @@collision

        ; Graphical movement: one tile over 12 frames
        mov r6,r6,lsl #9
        mov r11,r11,lsl #9

        ; Face the pushed target toward the pusher (opposite push direction)
        add r1,r8,#4
        and r1,r1,#7
        mov r0,r5
        bl MakeMonsterIdleInDirection

        mov r0,r4
        mov r1,#0
        mov r2,r8
        bl ChangeMonsterAnimation

        ; Hurt animation
        mov r0,r5
        mov r1,#6
        add r2,r8,#4
        and r2,r2,#7
        bl ChangeMonsterAnimation

        mov r10,#12
    @@walk_loop:
        mov r0,r4
        mov r1,r6
        mov r2,r11
        bl IncrementEntityPixelPosXY

        mov r0,r5
        mov r1,r6
        mov r2,r11
        bl IncrementEntityPixelPosXY

        mov r0,#0
        bl AdvanceFrame

        subs r10,r10,#1
        bne @@walk_loop

        mov r0,r5
        ldr r1,[sp]
        ldr r2,[sp,#0x04]
        mov r3,#0
        bl MoveMonsterToPos
        mov r0,r4
        ldr r1,[sp,#0x08]
        ldr r2,[sp,#0x0C]
        mov r3,#0
        bl MoveMonsterToPos

        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos
        mov r0,r5
        mov r1,#0
        bl UpdateEntityPixelPos

        mov r0,r4
        mov r1,#7
        mov r2,r8
        bl ChangeMonsterAnimation
        mov r0,r5
        mov r1,#7
        add r2,r8,#4
        and r2,r2,#7
        bl ChangeMonsterAnimation

        mov r0,r5
        bl CheckTileTriggers
        mov r0,r4
        bl CheckTileTriggers

        mov r0,#1
        b @@end

    @@collision:

        ; Check for a blocking monster on the destination tile
        ldr r0,[sp]
        ldr r1,[sp,#0x04]
        bl GetTileSafe
        mov r10,#0
        cmp r0,#0
        beq @@animate_collision
        ldr r10,[r0,#0xC]
        cmp r10,r4
        moveq r10,#0
        cmp r10,r5
        moveq r10,#0

    @@animate_collision:

        ; Bounce target in place; pusher does not move.
        mov r0,r5
        mov r1,r8
        bl AnimatePushCollision

        ; Damage any blocking monster.
        cmp r10,#0
        beq @@damage_target
        mov r0,r4
        mov r1,r10
        mov r2,#1
        mov r3,r7
        bl DealCollisionDamage

    @@damage_target:

        ; Damage the pushed target.
        mov r0,r4
        mov r1,r5
        mov r2,#1
        mov r3,r7
        bl DealCollisionDamage
        mov r0,#2
        b @@end

    @@fail:
        mov r0,#0
    @@end:
        add sp,sp,#0x10
        pop {r4-r8,r10-r11,pc}