; ------------------------------------------------------------------------------
; ROLLCALL
; ---
; [Bonus Action]
; Draws all team members to the user.
; ---
; Target : Allies except user
; Range : Floor
; ------------------------------------------------------------------------------

.relativeinclude on
.nds
.arm

.definelabel MaxSize, 0x2598

; For EU
.definelabel MoveStartAddress, 0x02330B74
.definelabel MoveJumpAddress, 0x0233310C

.definelabel DoMoveWildCall, 0x232D734


; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize

;-----------------------------------------------------------------;
;                          MOVE EFFECT                            ;
;-----------------------------------------------------------------;

RollCall:
		
		; Rollcall
		mov r0,r9
		mov r1,r9
		mov r2,r8
		mov r3, #0
		bl DoMoveWildCall

	@@end_move:
        mov r0,#0
        mov r1,#0
        bl EndAction

		b MoveJumpAddress

;-----------------------------------------------------------------;
;                           FUNCTIONS                             ;
;-----------------------------------------------------------------;

.include "lib/EndAction.asm"

.pool
.endarea
.close