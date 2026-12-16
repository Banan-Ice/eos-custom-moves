;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MakeMonsterIdleInDirection
        .definelabel MakeMonsterIdleInDirection, 0x2305528
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetPositionAdjacentTile.asm"
    ; .include "lib/FindNearestSafeTileDirection.asm"
    ; .include "lib/CanForceMoveToTile.asm"
    ; .include "lib/MoveForwardOneTile.asm"
    ; .include "lib/MoveForwardOneTileAnimation.asm"
    ; .include "lib/GetTileTerrainInfo.asm"
    ; .include "lib/GetEntityDirection.asm"
    ; .include "lib/TryTerrainSplash.asm"

TryTerrainSplash:
    ;-----------------------------------------------------------------
    ; Tries one emergency step toward normal ground within maxDistance.
    ; If no safe route exists, tries one step straight ahead.
    ; Only runs native tile triggers on NORMAL terrain.
    ;
    ; r0: Entity pointer
    ; r1: Maximum safe-path search distance (1 or 2)
    ;
    ; return r0: 1 = moved
    ;            0 = blocked / immobilized / no valid destination
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#8

        mov r4,r0                  ; Entity pointer
        mov r8,r1                  ; Max safe-path search distance
        cmp r4,#0
        beq @@fail

        ; Read current facing.
        mov r0,r4
        bl GetEntityDirection
        cmp r0,#0
        blt @@fail
        mov r5,r0                  ; Current facing

        ; Find the first direction of a safe route within maxDistance.
        mov r0,r4
        mov r1,r5
        mov r2,r8
        bl FindNearestSafeTileDirection
        cmp r0,#0
        bge @@safe_direction

        ; No safe path: try one step straight ahead.
        mov r6,r5
        mov r8,#1                  ; Fallback needs validation
        b @@calculate_destination

    @@safe_direction:
        mov r6,r0
        mov r8,#0                  ; Direction already validated

    @@calculate_destination:
    
        ; Calculate adjacent destination from the selected direction.
        add r0,r4,#4               ; Entity position pointer
        mov r1,r6                  ; Chosen direction
        mov r2,sp                  ; Output position (X, Y)
        bl GetPositionAdjacentTile

        ; Only the fallback direction requires an accessibility check.
        ; A safe-path direction was already validated by pathfinding.
        cmp r8,#0
        beq @@inspect_terrain
        mov r0,r4
        mov r1,sp
        mov r2,#1                  ; Check monster occupancy
        mov r3,#0                  ; No corner cutting
        bl CanForceMoveToTile
        cmp r0,#2
        blt @@fail

    @@inspect_terrain:

        ; Only normal destination tiles should trigger native tile effects.
        mov r0,sp
        bl GetTileTerrainInfo
        cmp r0,#0
        beq @@fail
        cmp r1,#1                  ; Normal terrain
        moveq r7,#1
        movne r7,#0

        ; Face the chosen direction before moving.
        mov r0,r4
        mov r1,r6
        bl MakeMonsterIdleInDirection

        ; The callee handles immobilization and (optional) tile triggers.
        mov r0,r4
        mov r1,r7                  ; Trigger effects only on normal terrain
        mov r2,#12
        bl MoveForwardOneTile
        cmp r0,#0
        beq @@fail

    @@success:
        mov r0,#1
        b @@end

    @@fail:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r8,pc}

.pool