;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef DealDamage
        .definelabel DealDamage, 0x2333560
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES (include once in the parent move)
;-----------------------------------------------------------------

    ; .include "lib/GetAttackPosition.asm"
    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/HandleAttackPosition.asm"
    ; .include "lib/IsEntityAlive.asm"
    ; .include "lib/TryThawFireMove.asm"
    ; .include "lib/DealMoveDamage.asm"

DealMoveDamage:
    ;-----------------------------------------------------------------
    ; Deals native move damage with a configurable multiplier, modified
    ; by the attacker's position relative to the target's facing.
    ; Fire moves thaw frozen targets and deal half damage to them.
    ;
    ; r0: Attacker entity pointer
    ; r1: Target entity pointer
    ; r2: Move pointer
    ; r3: Base damage multiplier / 0x100 = 100% 
    ;     0xC0 = 75% / 0x80 = 50% / 0x40 = 25% 
    ;     0x180 = 150% / 0x200 = 200% / 0x300 = 300%
    ;
    ; return:
    ;   r0: Amount of damage dealt
    ;   r1: 1 = Target was KO'd, 0 = otherwise
    ;       (a target revived during damage processing is not KO'd)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}
        sub sp,sp,#8

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Target
        mov r6,r3                     ; Base multiplier
        str r2,[sp,#4]                ; Preserve move pointer

        ; Check whether the target is alive before the attack.
        mov r0,r5
        bl IsEntityAlive
        mov r7,r0                     ; Alive before damage (0/1)

        ; Fire versus frozen target: thaw attempt and x0.5 damage.
        mov r0,r4                     ; Attacker
        mov r1,r5                     ; Target
        ldr r2,[sp,#4]                ; Move pointer
        mov r3,#1
        bl TryThawFireMove
        cmp r0,#0
        movne r6,r6,lsr #1            ; Apply 50% penalty on thaw attempt

        ; Show position-based feedback and get relative attack position.
        mov r0,r4                     ; Attacker
        mov r1,r5                     ; Target
        bl HandleAttackPosition
        cmp r0,#2
        addge r6,r6,r6,lsr #2         ; Back/invisible (2 or 3): x1.25
        cmp r0,#0
        subeq r6,r6,r6,lsr #2         ; Front: x0.75

    @@deal_damage:
        mov r0,r4                     ; Attacker
        mov r1,r5                     ; Target
        ldr r2,[sp,#4]                ; Move pointer
        mov r3,r6                     ; Adjusted multiplier
        mov r12,#0
        str r12,[sp]                  ; Item ID = 0 (regular move)
        bl DealDamage
        mov r8,r0                     ; Preserve native damage return

        ; Return a KO if the target was alive before damage,
        mov r0,r5
        bl IsEntityAlive
        cmp r7,#0
        beq @@no_ko                   ; Target was already KO'd
        cmp r0,#0
        bne @@no_ko                   ; Target survived or was revived
        mov r1,#1
        b @@return

    @@no_ko:
        mov r1,#0

    @@return:
        mov r0,r8                     ; Restore native damage return
        add sp,sp,#8
        pop {r4-r8,pc}

.pool