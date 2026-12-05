;-----------------------------------------------------------------
; NATIVE DEPENDENCIES
;-----------------------------------------------------------------

    .ifndef GetDirectionTowardsPosition
        .definelabel GetDirectionTowardsPosition, 0x22E99D0
    .endif
    .ifndef DIRECTIONS_XY
        .definelabel DIRECTIONS_XY, 0x2352328
    .endif
    .ifndef ChangeMonsterAnimation
        .definelabel ChangeMonsterAnimation, 0x23053D4
    .endif
    .ifndef MakeMonsterIdleInDirectionIfValid
        .definelabel MakeMonsterIdleInDirectionIfValid, 0x230542C
    .endif
    .ifndef IncrementEntityPixelPosXY
        .definelabel IncrementEntityPixelPosXY, 0x22E23D0
    .endif
    .ifndef UpdateEntityPixelPos
        .definelabel UpdateEntityPixelPos, 0x22E2380
    .endif
    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif
    .ifndef PlayEffectAnimationPos
        .definelabel PlayEffectAnimationPos, 0x22E418C
    .endif
    .ifndef MoveMonsterToPos
        .definelabel MoveMonsterToPos, 0x22F8FFC
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

; .include "lib/CheckTileTriggers.asm"

WarpOneTile:
    ;-----------------------------------------------------------------
    ; Warps an entity to a destination tile.
    ;
    ; 6 walking frames -> warp effect #4 at destination ->
    ; appear half a tile before destination -> 6 walking frames.
    ;
    ; r0: entity pointer
    ; r1: destination position pointer (X/Y int16)
    ; r2: check tile triggers (0 = no, nonzero = yes)
    ;
    ; return r0: 1 if animated and moved, 0 if already there
    ;
    ; Caller handles terrain / occupancy checks.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#0x20

        mov r4,r0              ; Entity
        mov r5,r2              ; CheckTileTriggers flag

        ; Copy destination
        ldrh r0,[r1]
        strh r0,[sp]
        ldrh r0,[r1,#2]
        strh r0,[sp,#2]

        ; Entity's current logical tile
        ldr r0,[r4,#0x4]
        str r0,[sp,#0x4]

        ; Skip repeated positions
        ldr r1,[sp]
        cmp r0,r1
        beq @@unchanged

        ; Direction from current visual origin towards destination
        add r0,sp,#0x4
        mov r1,sp
        bl GetDirectionTowardsPosition
        mov r8,r0                ; r8 = movement direction

        ; Direction increments in graphical units (512 / frame)
        ldr r0,=DIRECTIONS_XY
        add r0,r0,r8,lsl #2
        ldrsh r6,[r0]
        ldrsh r7,[r0,#2]
        mov r6,r6,lsl #9        ; r6 = increments X per frame
        mov r7,r7,lsl #9        ; r7 = increments Y per frame

        ; Calcul destination graphical center
        ; Destination pixel X = current sprite X + (destX - originX)*6144
        ldrsh r1,[sp]
        ldrsh r2,[sp,#0x4]
        sub r1,r1,r2
        add r1,r1,r1,lsl #1
        mov r1,r1,lsl #11

        ldr r2,[r4,#0xC]        ; current X
        add r1,r1,r2
        str r1,[sp,#0x8]        ; Destination pixel X

        ; Destination pixel Y = current sprite Y + (destY - originY)*6144
        ldrsh r1,[sp,#2]
        ldrsh r2,[sp,#0x6]
        sub r1,r1,r2
        add r1,r1,r1,lsl #1
        mov r1,r1,lsl #11

        ldr r2,[r4,#0x10]      ; current Y
        add r1,r1,r2
        str r1,[sp,#0xC]       ; Destination pixel Y

        ; Begin walking in the chosen direction
        mov r0,r4
        mov r1,#0
        mov r2,r8
        bl ChangeMonsterAnimation

        ; First 6 frames
        mov r0,#6
        str r0,[sp,#0x18]
    @@first_half:
        mov r0,r4       ; Entity
        mov r1,r6       ; X increment
        mov r2,r7       ; Y increment
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        ldr r0,[sp,#0x18]
        subs r0,r0,#1
        str r0,[sp,#0x18]
        bne @@first_half

        ; Play warp effect at the destination tile
        mov r0,sp
        mov r1,#4
        mov r2,#0
        bl PlayEffectAnimationPos

        ; Place sprite 6 walking increments before destination
        ; Calcul X
        ldr r0,[sp,#0x8]
        add r1,r6,r6,lsl #1
        mov r1,r1,lsl #1
        sub r0,r0,r1
        str r0,[sp,#0x10]

        ; Calcul Y
        ldr r0,[sp,#0xC]
        add r1,r7,r7,lsl #1
        mov r1,r1,lsl #1
        sub r0,r0,r1
        str r0,[sp,#0x14]

        mov r0,r4
        add r1,sp,#0x10
        bl UpdateEntityPixelPos

        ; Last 6 frames
        mov r0,#6
        str r0,[sp,#0x18]
    @@second_half:
        mov r0,r4
        mov r1,r6
        mov r2,r7
        bl IncrementEntityPixelPosXY
        mov r0,#0
        bl AdvanceFrame
        ldr r0,[sp,#0x18]
        subs r0,r0,#1
        str r0,[sp,#0x18]
        bne @@second_half

        ; Commit destination as the entity's new logical tile
        mov r0,r4           ; Entity
        ldrsh r1,[sp]       ; destination X
        ldrsh r2,[sp,#2]    ; destination Y
        mov r3,#0           ; Preserve position history
        bl MoveMonsterToPos

        ; Sync sprite to logical position and both directions
        mov r0,r4
        mov r1,#0
        bl UpdateEntityPixelPos
        mov r0,r4
        mov r1,r8
        bl MakeMonsterIdleInDirectionIfValid

        ; Trigger destination tile effects when requested
        cmp r5,#0
        beq @@skip_tile_triggers
        mov r0,r4
        bl CheckTileTriggers

    @@skip_tile_triggers:

        mov r0,#1
        b @@end

    @@unchanged:
        mov r0,#0

    @@end:
        add sp,sp,#0x20
        pop {r4-r8,pc}