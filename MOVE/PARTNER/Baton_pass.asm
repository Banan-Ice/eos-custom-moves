; ------------------------------------------------------------------------------
; BATON PASS
; ---
; [Bonus Action]
; Switches positions with a target.
; Ally : Raises its Atk and Sp.Atk by one stage.
; Foe : lowers its Def and Spe.Def by one stage.
; ---
; Target : Everyone
; Range : Line
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.include "lib/stdlib_eu.asm"
.include "lib/dunlib_eu.asm"
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C
.definelabel DungeonRandInt, 0x22EB448
.definelabel SwapEntity, 0x022EBB28
.definelabel GetTileAtEntity, 0x022E1F68
.definelabel BoostSpeedOneStage, 0x231539C
.definelabel ApplyAquaRingHealing, 0x2318E48

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize

	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;

BatonPass:
	   
	    ; Switch position with target
		mov r0,r9
		bl GetTileAtEntity
		mov r10,r0
		mov r0,r9
		mov r1,r4
		mov r2,#0
		mov r2,#0
		bl SwapEntity 

		; Check if the swap occured
		mov r0,r9
		bl GetTileAtEntity
		cmp r0,r10
		moveq r10,#0
		beq MoveJumpAddress

        mov r0,r9
        ldr r1,=push_string
        bl SendMessageWithStringLog

	@@end_move:
    
        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

		b MoveJumpAddress


	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;


		.pool

push_string:
    .asciiz "test"

	.endarea
.close