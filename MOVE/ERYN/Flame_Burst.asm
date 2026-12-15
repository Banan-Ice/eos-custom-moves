; ------------------------------------------------------------------------------
; FLAME BURST
; ---
; [Action]
; Damages foes or heals allies, chaining to up to 3 additional targets.
; Multipliers double with each successive target : 25%, 50%, 100%, 200%.
; Each entity can be targeted only once per chain.
;
; The next target is chosen adjacent to the previous one, clockwise from
; that target's facing direction.
; ---
; Target : Everyone
; Range  : 2 tiles away
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel PlayEffectAnimationEntityStandard, 0x22E4C98

.create "./code_out.bin", 0x02330B74
    .org MoveStartAddress
    .area MaxSize

	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

FlameBurst:

        push {r4-r7,lr}
        sub sp,sp,#20           

        mov r6,#0x40        ; Shared healing/damage multiplier : 25%
        mov r7,#0           ; Impact index

    @@chain_loop:
        mov r5,#0           ; Next target

        ; neither search nor write target on the fourth impact
        cmp r7,#3
        bge @@animate_effect

        ; Append current target and immediately terminate the list.
        str r4,[sp,r7,lsl #2]        ; exclusions[index] = current
        add r0,r7,#1
        mov r1,#0
        str r1,[sp,r0,lsl #2]        ; exclusions[index + 1] = NULL

        ; Search next target
        mov r0,r4                    ; Center = current target
        mov r1,sp                    ; NULL-terminated exclusion array
        mov r2,#0                    ; Clockwise
        bl FindNextAdjacentEntity    ; r0 = next target or NULL
        mov r5,r0

    @@animate_effect:
        cmp r7,#0
        beq @@apply_effect
        mov r0,r4
        mov r1,#57
        bl PlayEffectAnimationEntityStandard

    @@apply_effect:
        mov r0,r9                    ; User
        mov r1,r4                    ; Current target
        bl IsTargetAlly
        cmp r0,#1
        bne @@damage

    @@heal:
        mov r0,r9
        mov r1,r4
        mov r2,r8
        mov r3,r6                    ; 25%, 50%, 100%, 200%
        bl HealMoveDamage
        b @@after_effect

    @@damage:
        mov r0,r9
        mov r1,r4
        mov r2,r8
        mov r3,r6                    ; 25%, 50%, 100%, 200%
        bl DealMoveDamage

    @@after_effect:
        cmp r5,#0
        beq @@end_move               ; No adjacent target / last impact
        mov r4,r5                    ; Advance along the chain
        mov r6,r6,lsl #1             ; Double multiplier
        add r7,r7,#1                 ; Next impact index
        b @@chain_loop

    @@end_move:
        add sp,sp,#20
        pop {r4-r7,lr} 

        mov r0,r9
        bl RestoreAllPPIfNeeded
        
        b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/IsEntityAlive.asm"
.include "lib/GetAttackPosition.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/HandleAttackPosition.asm"
.include "lib/TryThawFireMove.asm"
.include "lib/DealMoveDamage.asm"
.include "lib/CalculateMoveHealing.asm"
.include "lib/HealMoveDamage.asm"
.include "lib/IsTargetAlly.asm"
.include "lib/GetAlignedTileAndEntity.asm"
.include "lib/FindNextAdjacentEntity.asm"
.include "lib/RestoreAllPPIfNeeded.asm"

.pool
.endarea
.close

;-----------------------------------------------------------------;
;                        ANIMATION TABLE                          ;
;-----------------------------------------------------------------;

; animation_id_2 = 78
; animation_id_3 = 57