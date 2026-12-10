;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetTileTerrainInfo.asm"
    ; .include "lib/CheckTileTriggers.asm"
    ; .include "lib/ApplySecondaryTerrainPenalty.asm"
    ; .include "lib/ResolveEntityArrival.asm"

ResolveEntityArrival:
    ;-----------------------------------------------------------------
    ; Resolves effects on the entity's current tile after movement.
    ;
    ; r0: Entity pointer
    ;
    ; Normal terrain: CheckTileTriggers
    ; Secondary/chasm: ApplySecondaryTerrainPenalty
    ;
    ; return r0:
    ;   0 = No secondary terrain penalty processed
    ;   1 = At least one secondary terrain penalty processed
    ;
    ; IMPORTANT: May cause warps, movement or fainting. The caller
    ; must not assume the entity stays on its arrival tile.
    ;-----------------------------------------------------------------

        push {r4,lr}
        mov r4,r0

        cmp r4,#0
        beq @@no_penalty

        ; Get current tile terrain type.
        add r0,r4,#4
        bl GetTileTerrainInfo
        cmp r0,#0
        beq @@no_penalty

        cmp r1,#1                   ; Normal terrain
        beq @@normal
        cmp r1,#2                   ; Secondary terrain
        beq @@secondary
        cmp r1,#3                   ; Chasm
        beq @@secondary
        b @@no_penalty              ; Wall / unsupported terrain

    @@normal:
        mov r0,r4
        bl CheckTileTriggers
        b @@no_penalty              ; Native triggers are not secondary penalties

    @@secondary:
        mov r0,r4
        bl ApplySecondaryTerrainPenalty ; r0 = 0/1, preserve result
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        pop {r4,pc}

.pool