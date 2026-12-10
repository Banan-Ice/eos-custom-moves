;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif

    .ifndef DAMAGE_SOURCE_UNSEEN_FORCE
        .definelabel DAMAGE_SOURCE_UNSEEN_FORCE, 605
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/IsEntityAirborne.asm"
    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/IsEntityAlive.asm"
    ; .include "lib/ChasmTilePenalty.asm"

ChasmTilePenalty:
    ; ------------------------------------------------------------------------------
    ; Applies a chasm-terrain penalty:
    ; Message + visual + 999 fixed damage to non-airborne monsters.
    ;
    ; r0: Target entity pointer
    ;
    ; return r0:
    ;   0 = No penalty (invalid/dead target or airborne)
    ;   2 = Terminal penalty processed
    ; ------------------------------------------------------------------------------

        push {r4,lr}

        mov r4,r0                  ; Target

        cmp r4,#0
        beq @@no_penalty

        ; Check if target is alive.
        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@no_penalty

        ; Airborne monsters are immune to chasms.
        mov r0,r4
        bl IsEntityAirborne
        cmp r0,#0
        bne @@no_penalty

        ; Play falling animation.
        mov r0,r4
        mov r1,#62
        bl PlayEffectAnimationEntityStandard

        ; Display message and deal 999 damage in the same log group.
        mov r0,r4
        ldr r1,=999
        ldr r2,=DAMAGE_SOURCE_UNSEEN_FORCE
        ldr r3,=chasm_penalty_message_table
        bl DealFixedDamageWithMessage

        mov r0,#2
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        pop {r4,pc}

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
chasm_penalty_message_table:
    .word chasm_penalty_message_en
    .word chasm_penalty_message_fr

    chasm_penalty_message_en:
        .asciiz "[string:0] plummets into the abyss!"

    chasm_penalty_message_fr:
        .asciiz "[string:0] tombe dans l'abime !"

.align 4