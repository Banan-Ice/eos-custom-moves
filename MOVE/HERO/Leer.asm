; ------------------------------------------------------------------------------
; LEER
; ---
; [Bonus Action]
; Lowers the target's Def and Sp.Def by one stage.
; Front : turns the target around.
; Back  : grants Focus Energy to the user.
; ---
; Target : Foe
; Range  : Front
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel TryInflictFocusEnergyStatus, 0x23167E4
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
		mov r0,r9
		mov r1,r4
		mov r2,#2
		mov r3,#-1
		bl ModifyDefensiveStat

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

		; Turn the target 180 degrees using an absolute direction.
		ldr r0,[r4,#0xB4]           ; Target monster info
		ldrb r1,[r0,#0x4C]          ; Current facing direction
		add r1,r1,#4                ; Opposite direction
		and r1,r1,#7                ; Wrap to 0..7
		mov r0,r4                   ; Target entity
		bl TurnMonsterAround

		; Log a localized message with the target's name.
		mov r0,r4                   ; Message context: target
		ldr r1,=leer_turn_message_table
		mov r2,r4                   ; [string:0] = target
		mov r3,#1                   ; MESSAGE_STRING_0
		bl SendMessageCustom

    @@end_move:
        mov r0,#0
        mov r1,#0
        bl EndAction

		b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;
		
.include "lib/ModifyDefensiveStat.asm"
.include "lib/GetAttackPosition.asm"
.include "lib/TurnMonsterAround.asm"
.include "lib/SendMessageCustom.asm"
.include "lib/EndAction.asm"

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