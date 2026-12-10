;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MonsterIsType
        .definelabel MonsterIsType, 0x230287C
    .endif
    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif
    .ifndef TryInflictBurnStatus
        .definelabel TryInflictBurnStatus, 0x2312D98
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

    .ifndef TYPE_FIRE
        .definelabel TYPE_FIRE, 2
    .endif
    .ifndef DAMAGE_SOURCE_UNSEEN_FORCE
        .definelabel DAMAGE_SOURCE_UNSEEN_FORCE, 605
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/IsEntityAirborne.asm"
    ; .include "lib/IsEntityAlive.asm"
    ; .include "lib/IsEntityBurnt.asm"
    ; .include "lib/DealTargetFractionHPWithMessage.asm"
    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/LavaTilePenalty.asm"

LavaTilePenalty:
    ; ------------------------------------------------------------------------------
    ; Applies one of two lava-terrain penalties.
    ; Non-Fire grounded monsters: burn + damage.
    ; Non-Fire airborne monsters: burn only (no splash follow-up).
    ; Fire-type monsters: immune.
    ;
    ; r0: Target entity pointer
    ; r1: Penalty level (1 or 2)
    ;
    ; return r0:
    ;   0 = No damage penalty / stop processing (invalid, Fire-type, airborne)
    ;   1 = Level 1 damage penalty processed (50% current HP)
    ;   2 = Level 2 terminal damage penalty processed (999 damage)
    ; ------------------------------------------------------------------------------

        push {r4-r6,lr}
        sub sp,sp,#8

        mov r4,r0                  ; Target
        mov r5,r1                  ; Penalty level

        cmp r4,#0
        beq @@no_penalty
        cmp r5,#1
        blt @@no_penalty
        cmp r5,#2
        bgt @@no_penalty

        ; Check if target is alive.
        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@no_penalty

        ; Fire-type monsters are immune.
        mov r0,r4
        mov r1,#TYPE_FIRE
        bl MonsterIsType
        cmp r0,#0
        bne @@no_penalty

        ; Save whether the non-Fire target is airborne.
        mov r0,r4
        bl IsEntityAirborne
        mov r6,r0                  ; 1 = airborne, 0 = grounded

        ; Check if target is already burned.
        mov r0,r4
        bl IsEntityBurnt
        cmp r0,#0
        bne @@burn_done

        ; Apply Burn only if target isn't already burned.
        mov r0,#0
        str r0,[sp]                ; stack[0]: Apply status
        mov r0,r4                  ; User
        mov r1,r4                  ; Target
        mov r2,#1                  ; Extra effect flag
        mov r3,#0                  ; Log failure message
        bl TryInflictBurnStatus

    @@burn_done:

        ; Airborne targets take burn only, no TerrainSplash needed.
        cmp r6,#0
        bne @@no_penalty

        cmp r5,#1
        beq @@level_1

        b @@level_2

    @@level_1:

        ; Play lava animation.
        mov r0,r4
        mov r1,#76
        bl PlayEffectAnimationEntityStandard

        ; Pass custom message as fifth argument.
        ldr r0,=lava_penalty_message_1_table
        str r0,[sp]

        ; Deal 50% current HP with message in same log group.
        mov r0,r4
        mov r1,#1                  ; Exponent: 50%
        mov r2,#0                  ; Current HP
        ldr r3,=DAMAGE_SOURCE_UNSEEN_FORCE
        bl DealTargetFractionHPWithMessage

        mov r0,#1
        b @@end

    @@level_2:

        ; Play lava animation.
        mov r0,r4
        mov r1,#76
        bl PlayEffectAnimationEntityStandard

        ; Deal 999 fixed damage with its custom message.
        mov r0,r4
        ldr r1,=999
        ldr r2,=DAMAGE_SOURCE_UNSEEN_FORCE
        ldr r3,=lava_penalty_message_2_table
        bl DealFixedDamageWithMessage

        mov r0,#2
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r6,pc}

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
lava_penalty_message_1_table:
    .word lava_penalty_message_1_en
    .word lava_penalty_message_1_fr

    lava_penalty_message_1_en:
        .asciiz "[string:0] gets its paws scorched!"

    lava_penalty_message_1_fr:
        .asciiz "[string:0] se brule les pattes !"

.align 4
lava_penalty_message_2_table:
    .word lava_penalty_message_2_en
    .word lava_penalty_message_2_fr

    lava_penalty_message_2_en:
        .asciiz "[string:0] succumbs to the scorching heat!"

    lava_penalty_message_2_fr:
        .asciiz "[string:0] succombe a la chaleur étouffante !"

.align 4