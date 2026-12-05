; ------------------------------------------------------------------------------
; ATTRACT
; ---
; [Bonus Action]
; Lures the target towards the user (up to 5 tiles).
; Ally : Raises its Atk and Sp.Atk by one stage.
; Foe : lowers its Def and Sp.Def by one stage.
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
.definelabel MakeTargetFaceUserAndIdle, 0x22F1008

; File creation
.create "./code_out.bin", 0x02330B74
	.org MoveStartAddress
	.area MaxSize
    
	;-----------------------------------------------------------------;
	;                          MOVE EFFECT                            ;
	;-----------------------------------------------------------------;
		
Attract:

        ; Make target face user
        mov r0,r4
        mov r1,r9
        bl MakeTargetFaceUserAndIdle

        ; Pull target towards user (up to 5 tiles)
        mov r0,r4
        mov r1,#5
        bl MoveForwardNTiles

@@end_move:

        ; BONUS ACTION: +1 Speed
        mov r0,r9
        bl BoostSpeedIfNeeded

		b MoveJumpAddress

	;-----------------------------------------------------------------;
	;                           FUNCTIONS                             ;
	;-----------------------------------------------------------------;

.include "lib/MoveForwardNTiles.asm"
.include "lib/BoostSpeedIfNeeded.asm"

		.pool
	.endarea
.close