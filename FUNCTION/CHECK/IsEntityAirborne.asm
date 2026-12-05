;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef MonsterIsType
        .definelabel MonsterIsType, 0x230287C
    .endif
    .ifndef LevitateIsActive
        .definelabel LevitateIsActive, 0x2302844
    .endif
    .ifndef IsFloating
        .definelabel IsFloating, 0x23194AC
    .endif
    .ifndef TYPE_FLYING
        .definelabel TYPE_FLYING, 10
    .endif

IsEntityAirborne:
    ;-----------------------------------------------------------------
    ; r0: Entity pointer
    ;
    ; return r0: 1 = Flying type / active Levitate / floating
    ;            0 = not airborne
    ;-----------------------------------------------------------------

        push {r4,lr}

        mov r4,r0
        cmp r4,#0
        beq @@not_airborne

        mov r0,r4
        mov r1,#TYPE_FLYING
        bl MonsterIsType
        cmp r0,#0
        bne @@airborne

        mov r0,r4
        bl LevitateIsActive
        cmp r0,#0
        bne @@airborne

        mov r0,r4
        bl IsFloating
        cmp r0,#0
        bne @@airborne

    @@not_airborne:
        mov r0,#0
        pop {r4,pc}

    @@airborne:
        mov r0,#1
        pop {r4,pc}