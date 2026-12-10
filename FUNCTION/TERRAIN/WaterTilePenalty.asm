;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MonsterIsType
        .definelabel MonsterIsType, 0x230287C
    .endif
    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

    .ifndef TYPE_WATER
        .definelabel TYPE_WATER, 3
    .endif
        .ifndef DAMAGE_SOURCE_UNSEEN_FORCE
        .definelabel DAMAGE_SOURCE_UNSEEN_FORCE, 605
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/SendTargetMessage.asm"
    ; .include "lib/IsEntityAirborne.asm"
    ; .include "lib/DealTargetFractionHPWithMessage.asm"
    ; .include "lib/DealFixedDamageWithMessage.asm"
    ; .include "lib/IsEntityAlive.asm"
    ; .include "lib/WaterTilePenalty.asm"

WaterTilePenalty:
    ; ------------------------------------------------------------------------------
    ; Applies one of three water-terrain penalties :
    ; Messages + visuals + damage
    ;
    ; r0: Target entity pointer
    ; r1: Penalty level (1, 2, or 3)
    ;
    ; return r0:
    ;   0 = No penalty (invalid target/level or Water-type/airborne)
    ;   1 = Level 1 or 2 penalty processed
    ;   2 = Level 3 (terminal) penalty processed
    ; ------------------------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                  ; Target
        mov r5,r1                  ; Penalty level

        cmp r4,#0
        beq @@no_penalty
        cmp r5,#1
        blt @@no_penalty
        cmp r5,#3
        bgt @@no_penalty

        ; Check if target is alive.
        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@no_penalty

        ; Water-type monsters are immune.
        mov r0,r4
        mov r1,#TYPE_WATER
        bl MonsterIsType
        cmp r0,#0
        bne @@no_penalty

        ; Airborne monsters are immune.
        mov r0,r4
        bl IsEntityAirborne
        cmp r0,#0
        bne @@no_penalty

        cmp r5,#1
        beq @@level_1

        cmp r5,#2
        beq @@level_2
        
        b @@level_3

    @@level_1:

        ; Play water animation
        mov r0,r4
        mov r1,#2
        bl PlayEffectAnimationEntityStandard

        ; Custom message (5th argument on stack)
        sub sp,sp,#8
        ldr r0,=water_penalty_message_1_table
        str r0,[sp]

        ; Deal 25% current HP with message
        mov r0,r4
        mov r1,#2
        mov r2,#0
        ldr r3,=DAMAGE_SOURCE_UNSEEN_FORCE
        bl DealTargetFractionHPWithMessage

        add sp,sp,#8

        b @@normal_done

    @@level_2:

        ; Play water animation
        mov r0,r4
        mov r1,#2
        bl PlayEffectAnimationEntityStandard

        ; Custom message (5th argument on stack)
        sub sp,sp,#8
        ldr r0,=water_penalty_message_2_table
        str r0,[sp]

        ; Deal 50% current HP with message
        mov r0,r4
        mov r1,#1
        mov r2,#0
        ldr r3,=DAMAGE_SOURCE_UNSEEN_FORCE
        bl DealTargetFractionHPWithMessage

        add sp,sp,#8

        b @@normal_done

    @@level_3:

        ; Play water animation
        mov r0,r4
        mov r1,#2
        bl PlayEffectAnimationEntityStandard

        ; Display message and deal 999 damage
        mov r0,r4
        ldr r1,=999
        ldr r2,=DAMAGE_SOURCE_UNSEEN_FORCE
        ldr r3,=water_penalty_message_3_table
        bl DealFixedDamageWithMessage

        mov r0,#2
        b @@end

    @@normal_done:
        mov r0,#1
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        pop {r4-r6,pc}

.pool

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

.align 4
water_penalty_message_1_table:
    .word water_penalty_message_1_en
    .word water_penalty_message_1_fr

    water_penalty_message_1_en:
        .asciiz "[string:0] swallowed a mouthful of water!"

    water_penalty_message_1_fr:
        .asciiz "[string:0] boit la tasse !"

.align 4
water_penalty_message_2_table:
    .word water_penalty_message_2_en
    .word water_penalty_message_2_fr

    water_penalty_message_2_en:
        .asciiz "[string:0] is struggling to stay afloat!"

    water_penalty_message_2_fr:
        .asciiz "[string:0] lutte pour rester a flot !"

.align 4
water_penalty_message_3_table:
    .word water_penalty_message_3_en
    .word water_penalty_message_3_fr

    water_penalty_message_3_en:
        .asciiz "[string:0] is drowning!"

    water_penalty_message_3_fr:
        .asciiz "[string:0] se noie !"

.align 4