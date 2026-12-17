;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
.ifndef LowerOffensiveStat
    .definelabel LowerOffensiveStat, 0x231405C
.endif
.ifndef BoostOffensiveStat
    .definelabel BoostOffensiveStat, 0x23143FC
.endif

ModifyOffensiveStat:
    ;-----------------------------------------------------------------
    ; r0: User entity pointer
    ; r1: Target entity pointer
    ; r2: Stat index (0 = Attack, 1 = Special Attack, 2 = both)
    ; r3: Signed number of stages (+ boost, - lower, 0 = no change)
    ;-----------------------------------------------------------------

        push {r4-r8,lr}  
        sub sp,sp,#8      

        mov r4,r0                ; User
        mov r5,r1                ; Target
        mov r6,r2                ; First stat index
        mov r8,r3                ; Signed stages

        cmp r6,#2
        bhi @@done               ; Invalid stat index
        cmp r8,#0
        beq @@done               ; No change

        mov r7,r6                ; Last stat index
        cmp r6,#2
        moveq r6,#0              ; Both: start with stat 0
        moveq r7,#1              ; Both: finish with stat 1

        ; Always initialize both native stack flags to 1.
        mov r0,#1
        str r0,[sp]
        str r0,[sp,#4]

    @@stat_loop:
        mov r0,r4
        mov r1,r5
        mov r2,r6
        cmp r8,#0
        bgt @@boost

        ; Native lower function expects a positive stage count.
        rsb r3,r8,#0
        bl LowerOffensiveStat
        b @@next_stat

    @@boost:
        mov r3,r8
        bl BoostOffensiveStat

    @@next_stat:
        cmp r6,r7
        bge @@done
        add r6,r6,#1
        b @@stat_loop

    @@done:
        add sp,sp,#8
        pop {r4-r8,pc}