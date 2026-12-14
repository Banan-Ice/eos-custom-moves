; ------------------------------------------------------------------------------
; LEER
; ---
; [Bonus Action]
; Lowers the target's Def and Sp.Def by one stage.
; Front : turns the target around.
; Back  : grants Focus Energy to the user.
; ---
; Target : Foe
; Range : Front
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel TryInflictFocusEnergyStatus, 0x23167E4
.definelabel LowerDefensiveStat, 0x2314274
.definelabel PlayEffectAnimationEntityStandard, 0x22E4C98

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize
		
	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

Leer:

		; -1 Def & -1 Sp. Def
		sub sp,sp,#8
		mov r0,r9
		mov r1,r4
		mov r2,#0
		mov r3,#1
		str r3,[sp]
		str r3,[sp,#4]
		bl LowerDefensiveStat
		mov r0,r9
		mov r1,r4
		mov r2,#1
		mov r3,#1
		str r3,[sp]
		str r3,[sp,#4]
		bl LowerDefensiveStat
		add sp,sp,#8

        ; Determine attack position
        mov r0,r9
        mov r1,r4
        bl GetAttackPosition

        cmp r0,#2
        bge @@back_attack 

        cmp r0,#0
        beq @@front_attack

        b @@end_move

	@@back_attack:
		mov r0,r9
		mov r1,r9
		bl TryInflictFocusEnergyStatus

		b @@end_move

	@@front_attack:
		mov r0,r4
		mov r1, #62
		bl PlayEffectAnimationEntityStandard

		mov r0,r4
		mov r1,#4                   ; Rotate by 4 x 45 degrees (180 degrees)
		bl TurnMonsterAround

		; Log a localized message with the target's name.
		mov r0,r4                   ; Message context: target
		ldr r1,=leer_turn_message_table
		mov r2,r4                   ; [string:0] = target
		mov r3,#1                   ; MESSAGE_STRING_0
		bl SendMessageCustom

    @@end_move:
        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

		b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;
		
.include "lib/GetAttackPosition.asm"
.include "lib/TurnMonsterAround.asm"
.include "lib/BoostSpeedIfNeeded.asm"
.include "lib/SendMessageCustom.asm"

		.pool
		
	;-----------------------------------------------------------------;
	;                            STRING                               ;
	;-----------------------------------------------------------------;

.align 4
leer_turn_message_table:
    .word leer_turn_message_en
    .word leer_turn_message_fr

leer_turn_message_en:
    .asciiz "[string:0] looks away!"

leer_turn_message_fr:
    .asciiz "[string:0] détourne le regard !"

.align 4

.endarea
.close