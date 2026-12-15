;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef GetMoveCategory
        .definelabel GetMoveCategory, 0x2015270
    .endif
    .ifndef TryIncreaseHp
        .definelabel TryIncreaseHp, 0x2315D44
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/CalculateMoveHealing.asm"
    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/TryThawFireMove.asm"

HealMoveDamage:
    ;-----------------------------------------------------------------
    ; Calculates healing from the user's offense, move power, averaged
    ; user/target base defense, native damage variance, and
    ; critical-hit chance, and external 8.8 multiplier,
    ; then applies the healing to the target.
    ; Offensive category is inferred from the move ID.
    ;
    ; r0: User entity pointer
    ; r1: Target entity pointer
    ; r2: Move pointer
    ; r3: Healing multiplier (8.8 fixed, 0x100 = 100%)
    ;
    ; return r0: TryIncreaseHp success flag (1 = success, 0 = failure)
    ; return r1: Critical heal flag (1 = critical, 0 = normal)
    ; return r2: Requested healing amount (not actual HP gained)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#8                 ; Native stack argument + alignment

        mov r4,r0                    ; User
        mov r5,r1                    ; Target
        mov r6,r2                    ; Move
        mov r7,r3                    ; External healing multiplier (8.8)

        ; Fire move on frozen target: thaw, then x1.5 healing.
        mov r0,r4                    ; User
        mov r1,r5                    ; Target
        mov r2,r6                    ; Move
        mov r3,#2                    ; Healing message
        bl TryThawFireMove
        cmp r0,#0
        addne r7,r7,r7,lsr #1        ; +50% to the 8.8 multiplier

        ; Get category from the move ID (move::id at +0x4).
        ldrh r0,[r6,#0x4]
        bl GetMoveCategory
        mov r3,r5                    ; Target for average defensive stat
        mov r2,r0                    ; Category: physical=0, special=1

        ; Calculate healing. The helper also returns a critical flag.
        mov r0,r4
        mov r1,r6
        str r7,[sp]                  ; stack[0]: external healing multiplier
        bl CalculateMoveHealing
        mov r7,r0                    ; Requested HP restoration
        mov r8,r1                    ; Critical flag

        ; Display a localized message before applying a critical heal.
        cmp r8,#0
        beq @@apply_healing

        mov r0,r4                    ; Message context = User
        ldr r1,=critical_heal_table  ; English / French
        mov r2,#0                    ; No [string:0] substitution
        mov r3,#0                    ; No substitution or new group
        bl SendMessageCustom

    @@apply_healing:
        ; Apply healing with no max-HP increase.
        mov r0,#1
        str r0,[sp]                  ; Log failure if healing is impossible
        mov r0,r4                    ; User
        mov r1,r5                    ; Target
        mov r2,r7                    ; HP to restore
        mov r3,#0                    ; Max-HP boost
        bl TryIncreaseHp

        mov r1,r8                    ; Critical flag
        mov r2,r7                    ; Requested healing amount

        add sp,sp,#8
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
critical_heal_table:
    .word critical_heal_en
    .word critical_heal_fr

    critical_heal_en:
        .asciiz "A critical heal!"

    critical_heal_fr:
        .asciiz "Soin critique !"

.align 4