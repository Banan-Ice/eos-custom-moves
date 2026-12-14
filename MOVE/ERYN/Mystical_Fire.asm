; ------------------------------------------------------------------------------
; MYSTICAL FIRE
; ---
; [Action]
; Ally : restore up to 50% of its max HP.
; Foe : deal damage. 
; ---
; Target : Everyone
; Range : 2 tiles away
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize

	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

MysticalFire:

		; Check if target is ally or foe
		mov r0, r9
		mov r1, r4
		bl IsTargetAlly
		cmp r0,#1
		beq @@ally_target

	@@foe_target:
		; Deal damage
		mov r0,r9
		mov r1,r4
		mov r2,r8
		mov r3,#0x100
		bl DealMoveDamage

		b @@end_move
		
	@@ally_target:
		; Heal the target using the special damage formula.
		mov r0,r9                  ; User
		mov r1,r4                  ; Target
		mov r2,r8                  ; Move
		mov r3,#0x100              ; Healing multiplier
		bl HealMoveDamage
		mov r10,r0                 ; Healing success flag
				
	@@end_move:
		; ACTION: Restore PP
        mov r0,r9
		bl RestoreAllPPIfNeeded

		b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/GetAttackPosition.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/IsEntityAlive.asm"
.include "lib/TryThawFireMove.asm"
.include "lib/HandleAttackPosition.asm"
.include "lib/DealMoveDamage.asm"
.include "lib/RestoreAllPPIfNeeded.asm"
.include "lib/IsTargetAlly.asm"
.include "lib/HealTargetFractionMaxHP.asm"
.include "lib/CalculateMoveHealing.asm"
.include "lib/HealMoveDamage.asm"

.pool
.endarea
.close