;-----------------------------------------------------------------
; NATIVE DEPENDENCIES (EU)
;-----------------------------------------------------------------
    .ifndef GetMoveBasePower
        .definelabel GetMoveBasePower, 0x2013A74
    .endif
    .ifndef GetMoveCritChance
        .definelabel GetMoveCritChance, 0x2013BB8
    .endif
    .ifndef DungeonRandInt
        .definelabel DungeonRandInt, 0x22EB448
    .endif
    .ifndef MultiplyByFixedPoint
        .definelabel MultiplyByFixedPoint, 0x2001A54
    .endif
    .ifndef IntToFixedPoint64
        .definelabel IntToFixedPoint64, 0x2001C80
    .endif
    .ifndef FixedPoint32To64
        .definelabel FixedPoint32To64, 0x2001CD4
    .endif
    .ifndef FixedPoint64ToInt
        .definelabel FixedPoint64ToInt, 0x2001CB0
    .endif
    .ifndef MultiplyFixedPoint64
        .definelabel MultiplyFixedPoint64, 0x2001DF4
    .endif
    .ifndef DivideFixedPoint64
        .definelabel DivideFixedPoint64, 0x2001EC8
    .endif
    .ifndef AddFixedPoint64
        .definelabel AddFixedPoint64, 0x20021C8
    .endif
    .ifndef ClampedLn
        .definelabel ClampedLn, 0x20021F4
    .endif

;-----------------------------------------------------------------
; CalculateMoveHealing - simplified EoS damage formula
;-----------------------------------------------------------------
; Uses the user's base offense, offensive stage/multiplier,
; level, move base power, and mean base Defense/Sp. Defense.
; Critical hits use Focus Energy (guaranteed) or the move's base crit chance,
; and multiply healing by 1.5. The external multiplier is applied
; before integer conversion and native damage variance.
;
; No abilities, IQ, weather, type matchup,
; defensive stat stages/multipliers, or equipment effects.
;
; r0: User entity pointer
; r1: Move pointer
; r2: Category index (0 = Physical, 1 = Special)
; r3: Target entity pointer (for averaging defensive stats)
; stack[0]: Healing multiplier (8.8 fixed, 0x100 = 100%)
;
; return r0: Calculated healing amount (minimum 1)
; return r1: Critical heal flag (1 = critical, 0 = normal)
;
; Formula (before fixed-point rounding):
;   0.59765625 * (A + P) - 0.5 * D
;   + 50 * ln(10 * (L + (A-D)/8 + 50)) - 311
;
; Note: stage multipliers use the native OFFENSIVE_STAT_STAGE_MULTIPLIERS
; table, but no other native damage calculation functions are called.
; This is a prototype, not an exact reimplementation of CalcDamage.
;-----------------------------------------------------------------

CalculateMoveHealing:
        push {r4-r10,lr}
        sub sp,sp,#72                 ; 64 bytes fixed-point + multiplier + alignment

        ldr r12,[sp,#104]            ; Caller stack[0] (32-byte push + 72-byte frame)
        str r12,[sp,#64]              ; Preserve multiplier across native calls

        mov r4,r0                     ; User entity
        mov r5,r1                     ; Move
        mov r6,r2                     ; Category
        cmp r6,#1
        bhi @@minimum

        ldr r8,[r4,#0xB4]             ; Monster struct
        cmp r8,#0
        beq @@minimum

        ; D = floor((user base Defense + target base Defense) / 2).
        ; Ignore all defensive stages and multipliers for both monsters.
        add r0,r8,r6
        ldrb r7,[r0,#0x1C]            ; User defensive_stats[category]
        cmp r3,#0
        beq @@minimum
        ldr r0,[r3,#0xB4]             ; Target monster struct
        cmp r0,#0
        beq @@minimum
        add r0,r0,r6
        ldrb r0,[r0,#0x1C]            ; Target defensive_stats[category]
        add r7,r7,r0
        mov r7,r7,lsr #1              ; Average (round down)

        ; Get offensive stage multiplier (stage 10 = x1.0).
        add r0,r8,r6,lsl #1
        ldrsh r9,[r0,#0x24]           ; offensive_stages[category]
        cmp r9,#0
        movlt r9,#0
        cmp r9,#20
        movgt r9,#20
        ldr r0,=0x022C56F0          ; OFFENSIVE_STAT_STAGE_MULTIPLIERS (EU)
        ldr r9,[r0,r9,lsl #2]        ; Stage multiplier (8.8 fixed)

        ; A = floor(base_offense * stage_mult * off_mult).
        add r0,r8,r6
        ldrb r0,[r0,#0x1A]
        mov r0,r0,lsl #8
        mov r1,r9
        bl MultiplyByFixedPoint
        add r1,r8,r6,lsl #2
        ldr r1,[r1,#0x34]             ; offensive_multipliers[category]
        bl MultiplyByFixedPoint
        mov r10,r0,asr #8             ; A
        cmp r10,#0
        movlt r10,#0
        ldr r0,=999
        cmp r10,r0
        movgt r10,r0

        ; P = BASE move_power * stage_mult * off_mult (8.8 fixed).
        mov r0,r5                     ; Base power, no Ginseng/items
        bl GetMoveBasePower
        mov r0,r0,lsl #8
        mov r1,r9
        bl MultiplyByFixedPoint
        add r1,r8,r6,lsl #2
        ldr r1,[r1,#0x34]
        bl MultiplyByFixedPoint
        mov r9,r0                     ; P as 8.8 fixed

        ; Stack layout: 8-byte 64-bit fixed-point slots.
        ; 0: AT=(A+P), 8: D, 16: FLV, 24: TEMP,
        ; 32: ACCUMULATOR, 40: COEFFICIENT, 48: AUX, 56: LN.

        ; AT = A + P
        add r0,sp,#0
        mov r1,r9
        bl FixedPoint32To64
        add r0,sp,#48
        mov r1,r10
        bl IntToFixedPoint64
        add r0,sp,#0
        mov r1,r0
        add r2,sp,#48
        bl AddFixedPoint64

        ; D = averaged base defense (physical or special)
        add r0,sp,#8
        mov r1,r7
        bl IntToFixedPoint64

        ; FLV = L + (A-D)/8 + 50
        sub r9,r10,r7
        add r0,sp,#16
        mov r1,r9
        bl IntToFixedPoint64
        add r0,sp,#40
        mov r1,#0x800                 ; 8 in 8.8 fixed
        bl FixedPoint32To64
        add r0,sp,#16
        mov r1,r0
        add r2,sp,#40
        bl DivideFixedPoint64
        add r0,sp,#48
        ldrb r1,[r8,#0xA]            ; Attacker's level
        add r1,r1,#50
        bl IntToFixedPoint64
        add r0,sp,#16
        mov r1,r0
        add r2,sp,#48
        bl AddFixedPoint64

        ; LN = ln(clamp(floor(FLV * 10), 1, 2047))
        add r0,sp,#40
        mov r1,#0xA00                 ; 10 in 8.8 fixed
        bl FixedPoint32To64
        add r0,sp,#24
        add r1,sp,#16
        add r2,sp,#40
        bl MultiplyFixedPoint64
        add r0,sp,#24
        bl FixedPoint64ToInt
        mov r1,r0
        add r0,sp,#56
        bl ClampedLn

        ; ACC = (153/256) * AT
        add r0,sp,#40
        mov r1,#0x99
        bl FixedPoint32To64
        add r0,sp,#32
        add r1,sp,#0
        add r2,sp,#40
        bl MultiplyFixedPoint64

        ; ACC += (-1/2) * D
        add r0,sp,#40
        mov r1,#0x80
        rsb r1,r1,#0
        bl FixedPoint32To64
        add r0,sp,#24
        add r1,sp,#8
        add r2,sp,#40
        bl MultiplyFixedPoint64
        add r0,sp,#32
        mov r1,r0
        add r2,sp,#24
        bl AddFixedPoint64

        ; ACC += 50 * LN
        add r0,sp,#40
        ldr r1,=0x3200                ; 50 in 8.8 fixed
        bl FixedPoint32To64
        add r0,sp,#24
        add r1,sp,#56
        add r2,sp,#40
        bl MultiplyFixedPoint64
        add r0,sp,#32
        mov r1,r0
        add r2,sp,#24
        bl AddFixedPoint64

        ; ACC -= 311
        add r0,sp,#48
        ldr r1,=0xFFFEC900           ; -311 in 8.8 fixed
        bl FixedPoint32To64
        add r0,sp,#32
        mov r1,r0
        add r2,sp,#48
        bl AddFixedPoint64

        ; Apply external 8.8 multiplier to the 64-bit base result.
        ; This matches CalcDamage: multiplier before integer truncation
        ; and before the native damage variance.
        add r0,sp,#40
        ldr r1,[sp,#64]              ; Caller-supplied 8.8 multiplier
        bl FixedPoint32To64
        add r0,sp,#32                ; ACC = ACC * multiplier
        mov r1,r0
        add r2,sp,#40
        bl MultiplyFixedPoint64

        ; Convert the scaled formula result to integer HP first.
        ; This avoids modifying the working 64-bit fixed-point accumulator.
        add r0,sp,#32
        bl FixedPoint64ToInt
        cmp r0,#1
        movlt r0,#1
        mov r9,r0                     ; Base healing amount

        ; Native-style damage variance: [0xE000, 0x11FFF] / 65536.
        ; UMULL calculates the full 64-bit product without overflow.
        ; The integer division by 65536 is performed by shifting it right.
        ldr r0,=0x4000
        bl DungeonRandInt            ; [0, 0x3FFF]
        add r0,r0,#0xE000            ; Variance factor (16.16)
        umull r1,r2,r9,r0            ; 64-bit product = base * factor
        mov r9,r1,lsr #16
        orr r9,r9,r2,lsl #16        ; floor(product / 65536)
        cmp r9,#1
        movlt r9,#1

        mov r6,#0                     ; Default: normal healing

        ; Focus Energy guarantees a critical heal.
        ; statuses.sure_shot: monster + 0xA9 + 0x43 = 0xEC.
        ldrb r0,[r8,#0xEC]
        cmp r0,#4                     ; STATUS_SURE_SHOT_FOCUS_ENERGY
        beq @@critical_hit

        ; Otherwise roll using the move's base critical chance.
        ; All other critical-hit modifiers are deliberately ignored.
        mov r0,r5
        bl GetMoveCritChance
        mov r7,r0                     ; Crit chance (%): >=100 always succeeds
        cmp r7,#0
        ble @@no_critical
        mov r0,#100
        bl DungeonRandInt            ; Random integer in [0,99]
        cmp r0,r7
        bge @@no_critical

    @@critical_hit:
        mov r6,#1                     ; Critical heal flag
        add r9,r9,r9,lsr #1          ; Critical healing: x1.5 (integer truncation)

    @@no_critical:
        mov r0,r9
        mov r1,r6                     ; Return critical flag
        b @@end

    @@minimum:
        mov r0,#1
        mov r1,#0                     ; No critical on fallback

    @@end:
        add sp,sp,#72
        pop {r4-r10,pc}

.pool