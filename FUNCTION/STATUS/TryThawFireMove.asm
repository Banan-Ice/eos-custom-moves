;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetMoveTypeForMonster
        .definelabel GetMoveTypeForMonster, 0x2302CA8
    .endif
    .ifndef EndFrozenStatus
        .definelabel EndFrozenStatus, 0x23086A4
    .endif
    .ifndef SetMessageLogGroupStartFlag
        .definelabel SetMessageLogGroupStartFlag, 0x234BC24
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES (include once in the parent move)
;-----------------------------------------------------------------

    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/TryThawFireMove.asm"

TryThawFireMove:
    ;-----------------------------------------------------------------
    ; If a Fire-type move hits a frozen target, attempts to thaw it.
    ; Optionally displays a localized message based on the effect type.
    ;
    ; r0: Attacker entity pointer
    ; r1: Target entity pointer
    ; r2: Move pointer
    ; r3: Message mode:
    ;     0 = No custom message
    ;     1 = Damage message (thaw reduces damage)
    ;     2 = Healing message (thaw enhances healing)
    ;
    ; return r0: 1 = Thaw was attempted
    ;            0 = No thaw attempted
    ;-----------------------------------------------------------------

        push {r4-r8,lr}   

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Target
        mov r6,r2                     ; Move
        mov r7,r3                     ; Message mode

        cmp r4,#0
        beq @@no_thaw
        cmp r5,#0
        beq @@no_thaw
        cmp r6,#0
        beq @@no_thaw

        ; Get effective move type (includes dynamic type changes).
        mov r0,r4
        mov r1,r6
        bl GetMoveTypeForMonster
        cmp r0,#2                     ; TYPE_FIRE
        bne @@no_thaw

        ; Only a frozen target triggers a thaw attempt.
        ldr r0,[r5,#0xB4]             ; Monster pointer
        cmp r0,#0
        beq @@no_thaw
        ldrb r0,[r0,#0xC4]            ; monster::statuses::freeze
        cmp r0,#1                     ; STATUS_FROZEN_FROZEN
        bne @@no_thaw

        ; Start a new message group
        mov r0,#1
        bl SetMessageLogGroupStartFlag

        mov r0,r4
        mov r1,r5
        bl EndFrozenStatus

        ; Optional message after native thaw processing.
        cmp r7,#1
        ldreq r1,=thaw_damage_table
        beq @@send_message
        cmp r7,#2
        ldreq r1,=thaw_healing_table
        bne @@thawed

    @@send_message:
        mov r0,r4                     ; Message context = attacker
        mov r2,#0                     ; No name substitutions
        mov r3,#0                     ; No extra message flags
        bl SendMessageCustom

    @@thawed:
        mov r0,#1                     ; Attempt was made
        b @@end

    @@no_thaw:
        mov r0,#0

    @@end:
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
thaw_damage_table:
    .word thaw_damage_en
    .word thaw_damage_fr

    thaw_damage_en:
        .asciiz "Melting the ice softened the blow!"
    thaw_damage_fr:
        .asciiz "La fonte de la glace a amorti le coup !"

.align 4
thaw_healing_table:
    .word thaw_healing_en
    .word thaw_healing_fr

    thaw_healing_en:
        .asciiz "Melting the ice boosted the healing!"
    thaw_healing_fr:
        .asciiz "La fonte de la glace a renforcé les soins !"

.align 4