;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef EnsureCanStandCurrentTile
        .definelabel EnsureCanStandCurrentTile, 0x2321B6C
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
    ;.include "lib/DealTargetFractionHPWithMessage.asm"
    ;.include "lib/DealFixedDamageWithMessage.asm"
    ;.include "lib/WaterTilePenalty.asm"
    ;.include "lib/LavaTilePenalty.asm"
    ;.include "lib/ChasmTilePenalty.asm"
    ;.include "lib/ApplySecondaryTerrainPenalty.asm"

ApplySecondaryTerrainPenalty:
    ; ------------------------------------------------------------------------------
    ; Resolves secondary terrain hazards after forced movement.
    ; The terrain is checked again after each rescue attempt, so the
    ; appropriate penalty is selected if the target changes terrain.
    ;
    ; Water: levels 1 (25% HP), 2 (50% HP), 3 (999 HP). 
    ; Lava:  levels 1 (50% HP), 2 (999 HP).
    ; Chasm: levels 1 (999 HP)
    ;
    ; r0: Target entity pointer
    ;
    ; return r0:
    ;   0 = No penalty / no further processing
    ;   1 = At least one penalty processed (including terminal)
    ; ------------------------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                  ; Target
        mov r6,#0                  ; Any penalty processed?
        cmp r4,#0
        beq @@end

        ; First penalty (or immediate chasm penalty).
        mov r5,#1
        bl @@apply_current_penalty
        
        cmp r0,#0
        movne r6,#1                ; A penalty was processed
        cmp r0,#1
        bne @@end                  ; 0: immune/none; 2: terminal

        ; Target may have fainted from the penalty.
        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@end

        ; First rescue attempt: safe route within 2 tiles.
        mov r0,r4
        mov r1,#2
        bl TryTerrainSplash
        cmp r0,#0
        beq @@terminal_level       ; Failed rescue -> terminal by current terrain

        ; Re-evaluate the current tile: level 2, or immediate chasm.
        mov r5,#2
        bl @@apply_current_penalty

        cmp r0,#1
        bne @@end                  ; Normal/immune or terminal lava/chasm

        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@end

        ; Second and final rescue attempt: adjacent safe route only.
        mov r0,r4
        mov r1,#1
        bl TryTerrainSplash

    @@terminal_level:
        mov r5,#3
        bl @@apply_current_penalty

    @@end:
        mov r0,r6
        pop {r4-r6,pc}

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

@@apply_current_penalty:
    ; ------------------------------------------------------------;
    ; DISPATCH CURRENT TILE PENALTY
    ; r4: target 
    ; r5: requested stage (1-3)
    ;
    ; return r0: 0 = none, 1 = processed, 2 = terminal
    ; ------------------------------------------------------------;
        
        push {lr}
        sub sp,sp,#4

        mov r0,r4
        bl GetEntitySecondaryTerrainType

        cmp r0,#0
        beq @@water
        cmp r0,#1
        beq @@lava
        cmp r0,#2
        beq @@chasm
        mov r0,#0                 ; Not on secondary terrain

        b @@dispatch_end

    @@water:
        mov r0,r4
        mov r1,r5
        bl WaterTilePenalty

        b @@dispatch_end

    @@lava:
        mov r0,r4
        mov r1,r5
        cmp r1,#2
        movgt r1,#2             ; Lava has only two levels
        bl LavaTilePenalty

        b @@dispatch_end

    @@chasm:
        mov r0,r4
        bl ChasmTilePenalty

    @@dispatch_end:

        ; Only check position after a terminal penalty.
        cmp r0,#2
        bne @@dispatch_return

        ; Check if target survived (e.g. Reviver Seed).
        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@terminal_return

        ; Warp target if it cannot stand on its current tile.
        mov r0,r4
        bl EnsureCanStandCurrentTile

    @@terminal_return:
        mov r0,#2          ; Terminal penalty processed

    @@dispatch_return:
        add sp,sp,#4
        pop {pc}

.pool