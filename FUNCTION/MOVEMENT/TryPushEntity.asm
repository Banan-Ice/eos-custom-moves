;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif
    .ifndef PointCameraToMonster
        .definelabel PointCameraToMonster, 0x22E3804
    .endif
    .ifndef GetDirectionTowardsPosition
        .definelabel GetDirectionTowardsPosition, 0x22E99D0
    .endif
    .ifndef AdvanceFrame
        .definelabel AdvanceFrame, 0x22EA990
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/GetPositionAdjacentTile.asm"
    ;.include "lib/GetEntityAdjacentTile.asm"
    ;.include "lib/IsNormalTile.asm"
    ;.include "lib/IsSecondaryTile.asm"
    ;.include "lib/GetCurrentSecondaryTerrainType.asm"
    ;.include "lib/GetEntitySecondaryTerrainType.asm"
    ;.include "lib/IsEntityAlive.asm"
    ;.include "lib/IsEntityAirborne.asm"
    ;.include "lib/IsEntityBurnt.asm"
    ;.include "lib/CanForceMoveToTile.asm"
    ;.include "lib/FindNearestSafeTileDirection.asm"
    ;.include "lib/AnimateWalkOneTile.asm"
    ;.include "lib/MoveForwardOneTile.asm"
    ;.include "lib/CheckTileTriggers.asm"
    ;.include "lib/TryTerrainSplash.asm"
    ;.include "lib/DealFixedDamageWithMessage.asm"
    ;.include "lib/DealTargetFractionHPWithMessage.asm"
    ;.include "lib/DealCollisionDamage.asm"
    ;.include "lib/SendTargetMessage.asm"
    ;.include "lib/WaterTilePenalty.asm"
    ;.include "lib/LavaTilePenalty.asm"
    ;.include "lib/ChasmTilePenalty.asm"
    ;.include "lib/ApplySecondaryTerrainPenalty.asm"
    ;.include "lib/AnimatePushCollision.asm"
    ;.include "lib/AnimatePushOneTile.asm"
    ;.include "lib/WaitFrame.asm"
    ;.include "lib/TryPushEntity.asm"

TryPushEntity:
    ;-----------------------------------------------------------------
    ; Pushes a target up to N tiles away from the pusher.
    ; Native tile triggers run on normal terrain only.
    ; Secondary terrain penalties run once, at the end of the push.
    ;
    ; r0: Pusher entity pointer
    ; r1: Target entity pointer
    ; r2: Number of tiles to push (> 0)
    ;
    ; return r0:
    ;   Number of tiles actually pushed (0 if none / invalid)
    ;-----------------------------------------------------------------

        push {r4-r6,r8,r10-r11,lr}     ; 28 bytes
        sub sp,sp,#0xC                ; 12 bytes; total stack alignment = 40

        mov r4,r0                     ; Pusher
        mov r5,r1                     ; Target
        mov r6,r2                     ; Remaining tiles
        mov r11,#0                    ; Successfully pushed tiles

        cmp r4,#0
        beq @@end_no_camera
        cmp r5,#0
        beq @@end_no_camera
        cmp r4,r5
        beq @@end_no_camera
        cmp r6,#0
        ble @@end_no_camera

        ; Select one push direction for the entire sequence.
        ; If logical positions overlap, use the pusher's facing.
        ldr r0,[r4,#4]
        ldr r1,[r5,#4]
        cmp r0,r1
        beq @@use_facing

        add r0,r4,#4
        add r1,r5,#4
        bl GetDirectionTowardsPosition
        and r8,r0,#7
        b @@start_push

    @@use_facing:

        ldr r0,[r4,#0xB4]
        ldrb r8,[r0,#0x4C]
        and r8,r8,#7

    @@start_push:

        ; Follow the pushed target throughout the entire resolution.
        mov r0,r5
        mov r1,#1
        bl PointCameraToMonster

    @@push_loop:

        ; [sp] = next target position in the push direction.
        mov r0,r5
        mov r1,r8
        mov r2,sp
        bl GetEntityAdjacentTile

        ; 0 = blocked, 1 = occupied, 2/3 = free.
        mov r0,r5
        mov r1,sp
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@collision

        mov r0,r5
        mov r1,r8
        bl AnimatePushOneTile

        ; Do not trigger native warps on water/lava/chasm.
        add r0,r5,#4                  ; Current entity position
        bl IsNormalTile
        cmp r0,#0
        beq @@after_tile_triggers

        mov r0,r5
        bl CheckTileTriggers

    @@after_tile_triggers:

        add r11,r11,#1
        subs r6,r6,#1
        bne @@push_loop

        ; Full push completed.
        b @@resolve_penalty

    @@collision:

        ; Find the blocking monster, if any.
        ldrsh r0,[sp]
        ldrsh r1,[sp,#2]
        bl GetTileSafe
        mov r10,#0
        cmp r0,#0
        beq @@animate_collision
        ldr r10,[r0,#0xC]
        cmp r10,r5
        moveq r10,#0
        cmp r10,r4
        moveq r10,#0

    @@animate_collision:

        ; Play the pushed monster's collision movement.
        mov r0,r5
        mov r1,r8
        bl AnimatePushCollision

        ; Damage and animate the pushed monster FIRST.
        mov r0,r5                     ; Pushed monster
        mov r1,r6                     ; Remaining tiles
        cmp r10,#0
        moveq r2,#COLLISION_WALL      ; Wall/terrain obstruction
        movne r2,#COLLISION_MONSTER   ; Another monster blocks the tile
        bl DealCollisionDamage

        ; Damage and animate the blocking monster SECOND.
        cmp r10,#0
        beq @@after_collision_damage

        mov r0,r10                    ; Blocking monster
        mov r1,r6                     ; Remaining tiles
        mov r2,#COLLISION_BLOCKER
        bl DealCollisionDamage

    @@after_collision_damage:
        cmp r11,#0                    ; No movement -> no terrain penalty
        beq @@end

    @@resolve_penalty:

        ; Apply the hazard only if the target is still alive.
        mov r0,r5
        bl IsEntityAlive
        cmp r0,#0
        beq @@end

        mov r0,r5
        bl ApplySecondaryTerrainPenalty

    @@end:

        ; Wait 24 frames before restoring camera.
        mov r0,#24
        bl WaitFrame

        ; Restore camera focus to pusher.
        mov r0,r4
        mov r1,#1
        bl PointCameraToMonster

    @@end_no_camera:
        mov r0,r11                    ; Tiles actually pushed
        add sp,sp,#0xC
        pop {r4-r6,r8,r10-r11,pc}

.pool