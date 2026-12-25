; ------------------------------------------------------------------------------
; INFLICT BURN CUSTOM (Explorers of Sky, EU)
; ------------------------------------------------------------------------------
; r0: User entity pointer
; r1: Target entity pointer
; r2: Number of burn stacks to inflict (positive integer)
; r3: Synchronize flag (0 = disabled, nonzero = enabled)
;
; return r0: 1 = burn accepted (including when already at 10 stacks)
;            0 = blocked / invalid argument
;
; Calls CanInflictBurn (including its native failure messages).
; New native burns are initialized normally, with the original user context
; for TryActivateQuickFeet. Every successful application resets the native
; burn damage countdown to 255 (the maximum for its uint8 field).
;
; Experimental stack storage: monster + 0x0B.
; High nibble 0xA = initialization marker, low nibble = stacks (0..10).
; When the native burn is absent, stacks restart from zero.
;
; Synchronize: if enabled and active on the target, attempt to apply the
; ORIGINAL requested count to the user. CanInflictBurn uses reversed entity
; arguments, and the recursive InflictBurnCustom call passes r3=0 to avoid
; infinite reflection. The custom behavior applies on every accepted burn,
; including when the target was already burning.
;
; Calling move includes (once, in this order):
;   .include "lib/GetSecondaryTerrainType.asm"
;   .include "lib/CanInflictBurn.asm"
;   .include "lib/SendMessageCustom.asm"
;   .include "lib/InflictBurnCustom.asm"
; ------------------------------------------------------------------------------

.ifndef CalcStatusDuration
    .definelabel CalcStatusDuration, 0x022EB530
.endif
.ifndef BURN_TURN_RANGE
    .definelabel BURN_TURN_RANGE, 0x022C51CC
.endif
.ifndef UpdateStatusIconFlags
    .definelabel UpdateStatusIconFlags, 0x022E4464
.endif
.ifndef TryActivateQuickFeet
    .definelabel TryActivateQuickFeet, 0x0231587C
.endif
.ifndef AbilityIsActiveVeneer
    .definelabel AbilityIsActiveVeneer, 0x023027A4
.endif
.ifndef SetMessageLogPreprocessorArgsNumberVal
    .definelabel SetMessageLogPreprocessorArgsNumberVal, 0x0234BC9C
.endif

InflictBurnCustom:

        push {r4-r8,lr}
        sub sp,sp,#8                 ; Keep 8-byte alignment
        mov r4,r0                    ; User
        mov r5,r1                    ; Target
        mov r6,r2                    ; Original requested stack count
        str r3,[sp]                  ; Keep Synchronize flag across calls

        cmp r4,#0
        beq @@blocked
        cmp r5,#0
        beq @@blocked
        cmp r6,#0
        ble @@blocked

        ; 1. Check whether the target can be burned.
        mov r0,r4
        mov r1,r5
        bl CanInflictBurn
        cmp r0,#0
        beq @@blocked

        ldr r7,[r5,#0xB4]            ; Target monster struct
        cmp r7,#0
        beq @@blocked

        ; Start Charge animation
        mov r0,r9
        mov r1,#6
        mvn r2,#0                 ; DIR_NONE = -1 (keep current direction)
        bl ChangeMonsterAnimation

        mov r0,r5
        ldr r1,=76
        bl PlayEffectAnimationEntityStandard

        ; 2. Initialize the native status only when not already burned.
        ldrb r0,[r7,#0xBF]           ; statuses.burn.val
        cmp r0,#1
        beq @@existing_burn
        mov r0,#1
        strb r0,[r7,#0xBF]           ; STATUS_BURN_BURN

        mov r0,r5
        ldr r1,=BURN_TURN_RANGE
        mov r2,#1
        bl CalcStatusDuration
        add r0,r0,#1
        strb r0,[r7,#0xC0]           ; burn_turns

        mov r0,#0
        strb r0,[r7,#0xC2]           ; Native poisoned-damage counter reset

        ; Native Quick Feet activation on first burn, with true attacker.
        mov r0,r4
        mov r1,r5
        bl TryActivateQuickFeet

        mov r8,#0                    ; New burn: discard old custom stacks
        b @@add_stacks

    @@existing_burn:
        ; Read saved stacks only if initialized by our custom function.
        ldrb r8,[r7,#0x0B]
        and r0,r8,#0xF0
        cmp r0,#0xA0
        andeq r8,r8,#0x0F
        movne r8,#0

    @@add_stacks:
        ; Clamp even an old/corrupted value, then saturate at 10 stacks.
        cmp r8,#10
        movgt r8,#10
        rsb r0,r8,#10                ; Available stack slots
        cmp r6,r0
        movlt r0,r6                  ; Actual stacks added = min(request, room)
        str r0,[sp,#4]
        add r8,r8,r0                 ; New total (0..10)
        orr r0,r8,#0xA0
        strb r0,[r7,#0x0B]

        ; 3. Always delay the next native burn tick as much as possible.
        mov r0,#255                  ; uint8 max = 255
        strb r0,[r7,#0xC1]           ; burn_damage_countdown

        mov r0,r5
        bl UpdateStatusIconFlags

        ; 4. Set number substitutions for the normal message.
        mov r0,#0
        ldr r1,[sp,#4]               ; Number actually added
        bl SetMessageLogPreprocessorArgsNumberVal

        mov r0,#1
        mov r1,r8                    ; New total
        bl SetMessageLogPreprocessorArgsNumberVal

        ; At 10 stacks, use the special maximum-burn message.
        ldr r1,=inflict_burn_custom_msg
        cmp r8,#10
        bne @@show_message
        ldr r1,=inflict_burn_custom_max_msg
    @@show_message:
        mov r0,r5                    ; Message context = target
        mov r2,r5                    ; [string:0] = target name
        mov r3,#1
        bl SendMessageCustom

        ; 5. Optional Synchronize reflection onto the original user.
        ldr r0,[sp]                  ; Synchronize flag
        cmp r0,#0
        beq @@success
        cmp r4,r5                    ; No reflection onto self
        beq @@success

        mov r0,r5                    ; Target (ability holder)
        mov r1,#0x19                 ; ABILITY_SYNCHRONIZE
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@success

        ; Reversed check: target is the new user; original user is target.
        mov r0,r5
        mov r1,r4
        bl CanInflictBurn
        cmp r0,#0
        beq @@success

        ; Recursion is safe because r3=0 disables further Synchronize checks.
        mov r0,r5                    ; Reflector (original target)
        mov r1,r4                    ; Reflected target (original user)
        mov r2,r6                    ; Original requested count (not capped delta)
        mov r3,#0                    ; No second reflection
        bl InflictBurnCustom

    @@success:
        mov r0,#1
        add sp,sp,#8
        pop {r4-r8,pc}

    @@blocked:
        mov r0,#0
        add sp,sp,#8
        pop {r4-r8,pc}

.align 4
inflict_burn_custom_msg:
        .word inflict_burn_custom_en
        .word inflict_burn_custom_fr
inflict_burn_custom_en:
        .asciiz "[string:0] suffers [CS:H][digits:0] burns[CR] (total: [CS:H][digits:1][CR])!"
inflict_burn_custom_fr:
        .asciiz "[string:0] subit [CS:H][digits:0] brûlures[CR] (total : [CS:H][digits:1][CR]) !"

.align 4
inflict_burn_custom_max_msg:
        .word inflict_burn_custom_max_en
        .word inflict_burn_custom_max_fr
inflict_burn_custom_max_en:
        .asciiz "[string:0] suffers [CS:H]max burns[CR] (total: [CS:H]10[CR])!"
inflict_burn_custom_max_fr:
        .asciiz "[string:0] subit une [CS:H]brûlure max[CR] (total : [CS:H]10[CR]) !"
.align 4
.pool