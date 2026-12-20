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

;-----------------------------------------------------------------
; LOCAL VARIABLES
;-----------------------------------------------------------------

.ifndef TYPE_WATER
    .definelabel TYPE_WATER, 3
.endif
.ifndef TYPE_FIRE
    .definelabel TYPE_FIRE, 2
.endif
.ifndef DAMAGE_SOURCE_UNSEEN_FORCE
    .definelabel DAMAGE_SOURCE_UNSEEN_FORCE, 605
.endif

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

        push {r4,r5,lr}
        sub sp,sp,#4                 ; Preserve 8-byte stack alignment

        mov r4,r0                    ; Target
        mov r5,r1                    ; Level
        cmp r5,#1
        blt @@no_penalty
        cmp r5,#3
        bgt @@no_penalty

        ; Water-type and airborne targets are immune.
        mov r0,r4
        mov r1,#TYPE_WATER
        bl GetTilePenaltyTargetState
        cmp r0,#1                    ; 1 = alive, grounded, non-immune
        bne @@no_penalty

        ; Level 1: 25% (exponent 2)
        ; Level 2: 50% (exponent 1)
        ; Level 3: 999 fixed damage (exponent 0)
        sub r0,r5,#1
        ldr r3,=water_penalty_level_messages
        ldr r3,[r3,r0,lsl #2]        ; Message table for chosen level
        mov r0,r4
        mov r1,#2                    ; Water animation
        rsb r2,r5,#3                 ; Damage exponent = 3 - level
        bl ApplyTilePenaltyDamage
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        add sp,sp,#4
        pop {r4,r5,pc}

.pool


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
        sub sp,sp,#8                 ; 5th argument for TryInflictBurnStatus

        mov r4,r0                    ; Target
        mov r5,r1                    ; Level
        cmp r5,#1
        blt @@no_penalty
        cmp r5,#2
        bgt @@no_penalty

        ; Fire-type targets are immune. Keep airborne state for after Burn.
        mov r0,r4
        mov r1,#TYPE_FIRE
        bl GetTilePenaltyTargetState
        cmp r0,#0
        beq @@no_penalty
        mov r6,r0                    ; 1=grounded, 2=airborne

        ; Apply Burn only if the target is not already burned.
        mov r0,r4
        bl IsEntityBurnt
        cmp r0,#0
        bne @@burn_done

        mov r0,#0
        str r0,[sp]                  ; 5th arg: Apply status
        mov r0,r4                    ; User
        mov r1,r4                    ; Target
        mov r2,#1                    ; Extra effect flag
        mov r3,#0                    ; Log failure message
        bl TryInflictBurnStatus

    @@burn_done:
        ; Airborne, non-Fire: Burn only, no TerrainSplash follow-up.
        cmp r6,#2
        beq @@no_penalty

        ; Level 1: 50% (exponent 1)
        ; Level 2: 999 fixed damage (exponent 0)
        sub r0,r5,#1
        ldr r3,=lava_penalty_level_messages
        ldr r3,[r3,r0,lsl #2]        ; Message table for chosen level
        mov r0,r4
        mov r1,#76                   ; Lava animation
        rsb r2,r5,#2                 ; Damage exponent = 2 - level
        bl ApplyTilePenaltyDamage
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        add sp,sp,#8
        pop {r4-r6,pc}

.pool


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

        mov r4,r0
        mov r0,r4
        mvn r1,#0                    ; No type immunity check (sentinel -1)
        bl GetTilePenaltyTargetState
        cmp r0,#1                    ; Only grounded, alive targets fall
        bne @@no_penalty

        mov r0,r4
        mov r1,#62                   ; Falling animation
        mov r2,#0                    ; 999 fixed damage
        ldr r3,=chasm_penalty_message_table
        bl ApplyTilePenaltyDamage
        b @@end

    @@no_penalty:
        mov r0,#0

    @@end:
        pop {r4,pc}

.pool

;-----------------------------------------------------------------;
;                    INTERNAL SHARED HELPERS                      ;
;-----------------------------------------------------------------;

GetTilePenaltyTargetState:
    ; ------------------------------------------------------------------------------
    ; r0: Target entity pointer
    ; r1: Immune type (TYPE_WATER / TYPE_FIRE)
    ;     or -1 (no type check)
    ;
    ; return r0:
    ;   0 = invalid/dead target or type immune
    ;   1 = grounded
    ;   2 = airborne
    ; ------------------------------------------------------------------------------

        push {r4,r5,lr}
        sub sp,sp,#4    
        mov r4,r0
        mov r5,r1

        cmp r4,#0
        beq @@invalid

        mov r0,r4
        bl IsEntityAlive
        cmp r0,#0
        beq @@invalid

        cmn r5,#1                    ; -1: skip type check (chasm)
        beq @@check_airborne
        mov r0,r4
        mov r1,r5
        bl MonsterIsType
        cmp r0,#0
        bne @@invalid

    @@check_airborne:
        mov r0,r4
        bl IsEntityAirborne
        cmp r0,#0
        moveq r0,#1                  ; Alive and grounded
        movne r0,#2                  ; Alive and airborne
        b @@end

    @@invalid:
        mov r0,#0

    @@end:
        add sp,sp,#4
        pop {r4,r5,pc}

.pool


ApplyTilePenaltyDamage:
    ; ------------------------------------------------------------------------------
    ; r0: Target entity pointer
    ; r1: Effect animation ID
    ; r2: Fraction exponent (2=25%, 1=50%, 0=999 fixed damage)
    ; r3: Localized message-table pointer
    ;
    ; return r0:
    ;   1 = non-terminal
    ;   2 = terminal
    ; ------------------------------------------------------------------------------

        push {r4-r7,lr}
        sub sp,sp,#4   

        mov r4,r0                    ; Target
        mov r5,r1                    ; Animation ID
        mov r6,r2                    ; Fraction exponent / fixed flag
        mov r7,r3                    ; Message table

        mov r0,r4
        mov r1,r5
        bl PlayEffectAnimationEntityStandard

        cmp r6,#0
        beq @@fixed_damage

        ; Fractional damage (custom message passed as 5th argument).
        str r7,[sp]
        mov r0,r4
        mov r1,r6
        mov r2,#0                    ; Current HP
        ldr r3,=DAMAGE_SOURCE_UNSEEN_FORCE
        bl DealTargetFractionHPWithMessage
        mov r0,#1
        b @@end

    @@fixed_damage:
        mov r0,r4
        ldr r1,=999
        ldr r2,=DAMAGE_SOURCE_UNSEEN_FORCE
        mov r3,r7
        bl DealFixedDamageWithMessage
        mov r0,#2

    @@end:
        add sp,sp,#4
        pop {r4-r7,pc}

.pool

;-----------------------------------------------------------------;
;   DAMAGE MSG LOOKUP TABLES (1-based levels -> 0-based indexes)  ;
;-----------------------------------------------------------------;

.align 4
water_penalty_level_messages:
    .word water_penalty_message_1_table
    .word water_penalty_message_2_table
    .word water_penalty_message_3_table

.align 4
lava_penalty_level_messages:
    .word lava_penalty_message_1_table
    .word lava_penalty_message_2_table

;-----------------------------------------------------------------;
;                            STRINGS                              ;
;-----------------------------------------------------------------;

; WaterTilePenalty messages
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

; LavaTilePenalty messages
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

; ChasmTilePenalty messages
.align 4
chasm_penalty_message_table:
    .word chasm_penalty_message_en
    .word chasm_penalty_message_fr

    chasm_penalty_message_en:
        .asciiz "[string:0] plummets into the abyss!"

    chasm_penalty_message_fr:
        .asciiz "[string:0] tombe dans l'abime !"

.align 4