;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------

    .ifndef PlayEffectAnimationEntityStandard
        .definelabel PlayEffectAnimationEntityStandard, 0x22E4C98
    .endif
    .ifndef EndInvisibleClassStatus
        .definelabel EndInvisibleClassStatus, 0x230742C
    .endif

;-----------------------------------------------------------------
; CUSTOM DEPENDENCIES
;-----------------------------------------------------------------

    ; .include "lib/GetAttackPosition.asm"
    ; .include "lib/SendMessageCustom.asm"
    ; .include "lib/HandleAttackPosition.asm"

HandleAttackPosition:
    ;-----------------------------------------------------------------
    ; Determines attacker's position relative to target orientation,
    ; and displays the corresponding animation and messages.
    ;
    ; r0: Attacker entity pointer
    ; r1: Target entity pointer
    ;
    ; return r0: -1 = Same tile, 0 = Front, 1 = Side,
    ;            2 = Back, 3 = Invisible
    ;
    ; Invisible attackers use back feedback and lose invisibility.
    ; All variants share one animation and two message calls.
    ;-----------------------------------------------------------------

        push {r4-r8,lr}

        mov r4,r0                     ; Attacker
        mov r5,r1                     ; Target

        ; GetAttackPosition checks invisibility before geometric position.
        bl GetAttackPosition
        mov r6,r0                     ; -1 same / 0 front / 1 side / 2 back / 3 invisible

        cmp r6,#3
        beq @@shadow_attack
        cmp r6,#2
        beq @@back_attack
        cmp r6,#0
        beq @@front_attack
        b @@return                    ; Side / same tile: no feedback

    ; Only select the animation and attacker message here.
    @@shadow_attack:
        ldr r7,=429                   ; Surprised animation
        ldr r8,=move_damage_shadow_attacker_table
        b @@show_feedback

    @@back_attack:
        ldr r7,=429                   ; Surprised animation
        ldr r8,=move_damage_back_attacker_table
        b @@show_feedback

    @@front_attack:
        mov r7,#47                    ; Anticipation animation
        ldr r8,=move_damage_front_attacker_table

    ; Shared animation and two-message sequence for every attack variant.
    @@show_feedback:
        mov r0,r5                     ; Target
        mov r1,r7                     ; Selected animation ID
        bl PlayEffectAnimationEntityStandard

        mov r0,r5                     ; Message context: target
        mov r1,r8                     ; Selected attacker message table
        mov r2,r4                     ; [string:0] = attacker
        mov r3,#5                     ; MESSAGE_STRING_0 | new group
        bl SendMessageCustom

        cmp r6,#0
        ldreq r1,=move_damage_front_target_table
        ldrne r1,=move_damage_back_target_table
        mov r0,r5                     ; Message context: target
        mov r2,r5                     ; [string:0] = target
        mov r3,#1                     ; MESSAGE_STRING_0
        bl SendMessageCustom

        ; Reveal only after an invisible attack's messages.
        cmp r6,#3
        bne @@return
        mov r0,r4                     ; User
        mov r1,r4                     ; Target: attacker itself
        mov r2,#0                     ; Normal status removal messages
        bl EndInvisibleClassStatus

    @@return:
        mov r0,r6                     ; Final position (-1/0/1/2/3)
        pop {r4-r8,pc}

.pool

;-----------------------------------------------------------------
; STRINGS
;-----------------------------------------------------------------

.align 4
move_damage_front_attacker_table:
    .word move_damage_front_attacker_en
    .word move_damage_front_attacker_fr
    move_damage_front_attacker_en:
        .asciiz "[string:0] attacks head-on!"
    move_damage_front_attacker_fr:
        .asciiz "[string:0] attaque de face !"

.align 4
move_damage_front_target_table:
    .word move_damage_front_target_en
    .word move_damage_front_target_fr
    move_damage_front_target_en:
        .asciiz "[string:0] saw the attack coming!"
    move_damage_front_target_fr:
        .asciiz "[string:0] a vu venir l'attaque !"

.align 4
move_damage_back_attacker_table:
    .word move_damage_back_attacker_en
    .word move_damage_back_attacker_fr
    move_damage_back_attacker_en:
        .asciiz "[string:0] attacks from behind!"
    move_damage_back_attacker_fr:
        .asciiz "[string:0] attaque dans le dos !"

.align 4
move_damage_shadow_attacker_table:
    .word move_damage_shadow_attacker_en
    .word move_damage_shadow_attacker_fr
    move_damage_shadow_attacker_en:
        .asciiz "[string:0] attacks from the shadows!"
    move_damage_shadow_attacker_fr:
        .asciiz "[string:0] attaque depuis les ombres !"

.align 4
move_damage_back_target_table:
    .word move_damage_back_target_en
    .word move_damage_back_target_fr
    move_damage_back_target_en:
        .asciiz "[string:0] was caught off guard!"
    move_damage_back_target_fr:
        .asciiz "[string:0] est pris par surprise !"

.align 4