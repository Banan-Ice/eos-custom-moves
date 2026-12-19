;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetTileSafe
        .definelabel GetTileSafe, 0x2336D34
    .endif
    .ifndef GetDirectionTowardsPosition
        .definelabel GetDirectionTowardsPosition, 0x22E99D0
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ;.include "lib/SendMessageCustom.asm"
    ;.include "lib/IsEntityAlive.asm"
    ;.include "lib/IsEntityAirborne.asm"
    ;.include "lib/IsEntityBurnt.asm"
    ;.include "lib/IsEntityImmobilized.asm"
    ;.include "lib/GetAlignedTileAndEntity.asm"
    ;.include "lib/GetPositionAdjacentTile.asm"
    ;.include "lib/GetEntityAtPosition.asm"
    ;.include "lib/GetEntityDirection.asm"
    ;.include "lib/GetTileTerrainInfo.asm"
    ;.include "lib/GetCurrentSecondaryTerrainType.asm"
    ;.include "lib/GetEntitySecondaryTerrainType.asm"
    ;.include "lib/CanForceMoveToTile.asm"
    ;.include "lib/FindNearestSafeTileDirection.asm"
    ;.include "lib/MoveForwardOneTileAnimation.asm"
    ;.include "lib/MoveForwardOneTile.asm"
    ;.include "lib/PushEntityOneTileAnimation.asm"
    ;.include "lib/AnimatePushCollision.asm"
    ;.include "lib/WaitFrame.asm"
    ;.include "lib/TryTerrainSplash.asm"
    ;.include "lib/DealFixedDamageWithMessage.asm"
    ;.include "lib/DealTargetFractionHPWithMessage.asm"
    ;.include "lib/DealCollisionDamage.asm"
    ;.include "lib/WaterTilePenalty.asm"
    ;.include "lib/LavaTilePenalty.asm"
    ;.include "lib/ChasmTilePenalty.asm"
    ;.include "lib/ApplySecondaryTerrainPenalty.asm"
    ;.include "lib/CheckTileTriggers.asm"
    ;.include "lib/ResolveEntityArrival.asm"
    ;.include "lib/PushEntity.asm"
    ;.include "lib/PointCameraToPos.asm" 

PushEntity:
    ;-----------------------------------------------------------------
    ; Pushes a target up to N tiles away from the pusher.
    ; Native tile triggers run on normal terrain only.
    ; Secondary terrain penalties run once, at the end of the push.
    ;
    ; r0: Pusher entity pointer
    ; r1: Target entity pointer
    ; r2: Number of tiles to push (> 0)
    ; r3: Animation duration per tile (3, 6, 12, 24 frames; otherwise 6)
    ;
    ; return r0: Number of tiles actually pushed (0 if none / invalid)
    ;-----------------------------------------------------------------

        push {r4-r6,r8,r10-r11,lr}     ; 28 bytes
        sub sp,sp,#0xC4               ; 12 bytes scratch + 0xB8 temporary entity

        mov r4,r0                     ; Pusher
        mov r5,r1                     ; Target
        mov r6,r2                     ; Remaining tiles
        str r3,[sp,#4]                ; Animation duration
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

        mov r0,r4
        bl GetEntityDirection
        cmp r0,#0
        blt @@end_no_camera
        mov r8,r0                   ; Pusher's direction

    @@start_push:

        ; Slide camera to the pushed target over 8 frames.
        mov r0,r5                     ; Destination: pushed target
        mov r1,r4                     ; Source entity: pusher
        add r2,sp,#0xC                ; Temporary 0xB8-byte entity buffer
        mov r3,#4                     ; Slide duration (frames)
        bl SlideCameraToMonster

    @@push_loop:

        ; [sp] = next target position in the push direction.
        add r0,r5,#4
        mov r1,r8
        mov r2,sp
        bl GetPositionAdjacentTile

        ; 0 = blocked, 1 = occupied, 2/3 = free.
        mov r0,r5
        mov r1,sp
        mov r2,#1                  ; Check monster occupancy
        mov r3,#1                  ; Allow corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@collision

        mov r0,r5
        mov r1,r8
        ldr r2,[sp,#4]             ; Requested animation duration
        bl PushEntityOneTileAnimation

        ; Log the push once, after the first successful tile.
        cmp r11,#0
        bne @@push_message_done

        str r5,[sp]                    ; Fifth arg: [string:1] = Target
        mov r0,r4                      ; Message context = Pusher
        ldr r1,=push_message_table     ; [English, French]
        mov r2,r4                      ; [string:0] = Pusher
        mov r3,#3                      ; STRING_0 | STRING_1
        bl SendMessageCustom

    @@push_message_done:

        ; Do not trigger native warps on water/lava/chasm.
        add r0,r5,#4
        bl GetTileTerrainInfo
        cmp r0,#0
        beq @@after_tile_triggers

        cmp r1,#1                  ; Normal terrain
        bne @@after_tile_triggers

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
        mov r0,sp
        bl GetEntityAtPosition

        ; Ignore the pushed target and the pusher
        cmp r0,r5
        moveq r0,#0
        cmp r0,r4
        moveq r0,#0
        mov r10,r0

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

        ; Slide camera back to the pusher over 16 frames.
        mov r0,r4                     ; Destination: pusher
        mov r1,r4                     ; Source entity: pusher
        add r2,sp,#0xC                ; Reuse the same temporary entity buffer
        mov r3,#16                    ; Slide duration (frames)
        bl SlideCameraToMonster

        ; Wait 24 frames before restoring camera.
        mov r0,#10
        bl WaitFrame

    @@end_no_camera:
        mov r0,r11                    ; Tiles actually pushed
        add sp,sp,#0xC4
        pop {r4-r6,r8,r10-r11,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
push_message_table:
    .word push_message_en
    .word push_message_fr

    push_message_en:
        .asciiz "[string:0] pushes [string:1] away!"

    push_message_fr:
        .asciiz "[string:0] repousse [string:1] !"

.align 4