;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetMoveTypeForMonster
        .definelabel GetMoveTypeForMonster, 0x2302CA8
    .endif
    .ifndef EndFrozenStatus
        .definelabel EndFrozenStatus, 0x23086A4
    .endif

TryThawFireMove:
    ;-----------------------------------------------------------------
    ; Checks whether a Fire-type move targets a frozen monster.
    ; If both conditions are met, calls EndFrozenStatus.
    ;
    ; r0: Attacker entity pointer
    ; r1: Target entity pointer
    ; r2: Move pointer
    ;
    ; return r0: 1 = Thaw was attempted
    ;            0 = No thaw attempted
    ;-----------------------------------------------------------------

        push {r4-r6,lr}

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Target
        mov r6,r2                     ; Move

        ; Get effective move type (includes dynamic type changes).
        mov r0,r4
        mov r1,r6
        bl GetMoveTypeForMonster
        cmp r0,#2                     ; TYPE_FIRE
        bne @@no_thaw

        ; Only a frozen target triggers a thaw attempt.
        cmp r5,#0
        beq @@no_thaw
        ldr r0,[r5,#0xB4]             ; Monster pointer
        cmp r0,#0
        beq @@no_thaw
        ldrb r0,[r0,#0xC4]            ; monster::statuses::freeze
        cmp r0,#1                     ; STATUS_FROZEN_FROZEN
        bne @@no_thaw

        mov r0,r4
        mov r1,r5
        bl EndFrozenStatus
        mov r0,#1                     ; Attempt was made
        b @@end

    @@no_thaw:
        mov r0,#0

    @@end:
        pop {r4-r6,pc}
