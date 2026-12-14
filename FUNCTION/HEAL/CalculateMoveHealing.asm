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
    .ifndef AbilityIsActiveVeneer
        .definelabel AbilityIsActiveVeneer, 0x23027A4
    .endif
    .ifndef IqSkillIsEnabled
        .definelabel IqSkillIsEnabled, 0x23029AC
    .endif
    .ifndef NearbyAllyIqSkillIsEnabled
        .definelabel NearbyAllyIqSkillIsEnabled, 0x2338E58
    .endif
    .ifndef MonsterHasNegativeStatus
        .definelabel MonsterHasNegativeStatus, 0x2301060
    .endif
    .ifndef GetApparentWeather
        .definelabel GetApparentWeather, 0x2335748
    .endif
    .ifndef GetMoveTypeForMonster
        .definelabel GetMoveTypeForMonster, 0x2302CA8
    .endif
    .ifndef ClampedLn
        .definelabel ClampedLn, 0x20021F4
    .endif

CalculateMoveHealing:
    ;-----------------------------------------------------------------
    ; Reads the attacker's offensive stat, native offensive stages and
    ; multipliers, move base power, level and mean BASE defense of user
    ; and target. No target defensive modifiers or held items.
    ;
    ; Offensive effects: STAB, Guts, Huge Power, Pure Power, Hustle,
    ; Solar Power, Plus/Minus, Anger Point, Download, Aggressor,
    ; and nearby Cheerleader.
    ; Critical effects: Focus Energy, Sharpshooter, Super Luck, Sniper.
    ; Critical and external 8.8 multiplier precede random variance.
    ;
    ; r0: User entity pointer
    ; r1: Move pointer
    ; r2: Category index (0 Physical, 1 Special)
    ; r3: Target entity pointer
    ; stack[0]: Healing multiplier (8.8 fixed, 0x100 = 100%)
    ;
    ; return r0: Healing amount (minimum 1)
    ; return r1: Critical heal flag
    ;-----------------------------------------------------------------


        push {r4-r10,lr}
        sub sp,sp,#96                 ; fixed-point slots + locals, 8-byte aligned

        ldr r12,[sp,#128]             ; Caller stack[0] (32-byte push + 96-byte frame)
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
        str r0,[sp,#68]               ; Target monster pointer, used by Download
        add r0,r0,r6
        ldrb r0,[r0,#0x1C]            ; Target defensive_stats[category]
        add r7,r7,r0
        mov r7,r7,lsr #1              ; Average (round down)

        ; Start with the native offensive stage (neutral = 10).
        add r0,r8,r6,lsl #1
        ldrsh r9,[r0,#0x24]           ; offensive_stages[category]

        ; Aggressor IQ: +1 offensive stage.
        mov r0,r4
        mov r1,#0x22                  ; IQ_AGGRESSOR
        bl IqSkillIsEnabled
        cmp r0,#0
        addne r9,r9,#1

        ; Nearby ally Cheerleader IQ: +1 offensive stage.
        mov r0,r4
        mov r1,#0x32                 ; IQ_CHEERLEADER
        bl NearbyAllyIqSkillIsEnabled
        cmp r0,#0
        addne r9,r9,#1

        ; Download: +1 if the chosen category matches lower target defense.
        mov r0,r4
        mov r1,#0x60                 ; ABILITY_DOWNLOAD
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@no_download
        ldr r0,[sp,#68]              ; Target monster
        ldrb r1,[r0,#0x1C]           ; Defense
        ldrb r2,[r0,#0x1D]           ; Sp. Defense
        cmp r1,r2
        blo @@download_physical      ; Defense < Sp.Defense
        cmp r6,#1                    ; Defense >= Sp.Defense => Sp.Atk
        addeq r9,r9,#1
        b @@no_download
    @@download_physical:
        cmp r6,#0
        addeq r9,r9,#1
    @@no_download:

        ; Solar Power: +2 Sp.Atk stages in sun.
        cmp r6,#1
        bne @@no_solar_power
        mov r0,r4
        mov r1,#0x5A                 ; ABILITY_SOLAR_POWER
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@no_solar_power
        mov r0,r4
        bl GetApparentWeather
        cmp r0,#1                    ; WEATHER_SUNNY
        addeq r9,r9,#2
    @@no_solar_power:

        ; Anger Point active: override all offensive stages with 20.
        ldrb r0,[r8,#0x167]          ; monster::anger_point_flag
        cmp r0,#0
        beq @@no_anger_point
        mov r0,r4
        mov r1,#0x4F                 ; ABILITY_ANGER_POINT
        bl AbilityIsActiveVeneer
        cmp r0,#0
        movne r9,#20
    @@no_anger_point:

        cmp r9,#0
        movlt r9,#0
        cmp r9,#20
        movgt r9,#20
        ldr r0,=0x022C56F0          ; OFFENSIVE_STAT_STAGE_MULTIPLIERS (EU)
        ldr r9,[r0,r9,lsl #2]       ; Stage multiplier (8.8 fixed)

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

        ; Native offense abilities operate on A, not on move power P.
        ; A is r10, P is r9.

        ; Guts: x2 physical offense while affected by a negative status.
        cmp r6,#0
        bne @@no_guts
        mov r0,r4
        mov r1,#0x11                 ; ABILITY_GUTS
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@no_guts
        mov r0,r4
        mov r1,#1
        bl MonsterHasNegativeStatus
        cmp r0,#0
        addne r10,r10,r10
    @@no_guts:

        ; Huge Power / Pure Power: 33% chance of x1.5 physical offense.
        cmp r6,#0
        bne @@no_huge_power
        mov r0,r4
        mov r1,#0x22                 ; ABILITY_HUGE_POWER
        bl AbilityIsActiveVeneer
        cmp r0,#0
        bne @@roll_huge_power
        mov r0,r4
        mov r1,#0x4B                 ; ABILITY_PURE_POWER
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@no_huge_power
    @@roll_huge_power:
        mov r0,#100
        bl DungeonRandInt
        cmp r0,#33
        bge @@no_huge_power
        add r10,r10,r10,lsl #1
        mov r10,r10,asr #1
    @@no_huge_power:

        ; Hustle: x1.5 physical offense.
        cmp r6,#0
        bne @@no_hustle
        mov r0,r4
        mov r1,#0x30                 ; ABILITY_HUSTLE
        bl AbilityIsActiveVeneer
        cmp r0,#0
        addne r10,r10,r10,lsl #1
        movne r10,r10,asr #1
    @@no_hustle:

        ; Plus / Minus: x1.5 special offense when native dungeon flag
        ; for the user's side has the matching partner active.
        cmp r6,#1
        bne @@no_plus_minus
        ldrb r2,[r8,#0x6]            ; is_not_team_member
        cmp r2,#0
        moveq r2,#1                  ; Native side index (team = 1)
        movne r2,#0                  ; other = 0
        str r2,[sp,#72]              ; Preserve side across calls

        mov r0,r4
        mov r1,#0x38                 ; ABILITY_PLUS
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@check_minus
        ldr r0,=0x02354138           ; DUNGEON_PTR (EU)
        ldr r0,[r0]
        ldr r2,[sp,#72]
        add r0,r0,r2
        add r0,r0,#0x3000
        ldrb r0,[r0,#0xE36]          ; Plus partner flag, native offset
        cmp r0,#0
        addne r10,r10,r10,lsl #1
        movne r10,r10,asr #1
    @@check_minus:
        mov r0,r4
        mov r1,#0x3F                 ; ABILITY_MINUS
        bl AbilityIsActiveVeneer
        cmp r0,#0
        beq @@no_plus_minus
        ldr r0,=0x02354138
        ldr r0,[r0]
        ldr r2,[sp,#72]
        add r0,r0,r2
        add r0,r0,#0x3000
        ldrb r0,[r0,#0xE34]          ; Minus partner flag, native offset
        cmp r0,#0
        addne r10,r10,r10,lsl #1
        movne r10,r10,asr #1
    @@no_plus_minus:

        ; Match CalcDamage's modified-offense clamp, after abilities.
        cmp r10,#0
        movlt r10,#0
        ldr r0,=999
        cmp r10,r0
        movgt r10,r0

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
        ldrb r1,[r8,#0xA]             ; Attacker's level
        add r1,r1,#50
        bl IntToFixedPoint64
        add r0,sp,#16
        mov r1,r0
        add r2,sp,#48
        bl AddFixedPoint64

        ; LN = ln(clamp(floor(FLV * 10), 1, 2047))
        add r0,sp,#40
        mov r1,#0xA00                ; 10 in 8.8 fixed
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

        ; STAB: x1.5 when the move type matches either user type.
        ; No target type matchup, immunities, or defensive effects.
        mov r0,r4
        mov r1,r5
        bl GetMoveTypeForMonster
        ldrb r1,[r8,#0x5E]           ; Type 1
        cmp r0,r1
        beq @@apply_stab
        ldrb r1,[r8,#0x5F]           ; Type 2
        cmp r0,r1
        bne @@no_stab
    @@apply_stab:
        add r0,sp,#40
        mov r1,#0x180                ; STAB x1.5 (8.8)
        bl FixedPoint32To64
        add r0,sp,#32
        mov r1,r0
        add r2,sp,#40
        bl MultiplyFixedPoint64
    @@no_stab:

        ; Determine critical before variance; keep result in r6 (0/1).
        mov r6,#0
        ldrb r0,[r8,#0xEC]           ; Focus Energy
        cmp r0,#4
        beq @@critical_hit

        mov r0,r5
        bl GetMoveCritChance
        str r0,[sp,#76]              ; Critical chance (integer percent)

        ; Sharpshooter IQ: +15% (native SCOPE_LENS_CRIT_RATE_BOOST).
        mov r0,r4
        mov r1,#0x1D                 ; IQ_SHARPSHOOTER
        bl IqSkillIsEnabled
        cmp r0,#0
        ldrne r1,[sp,#76]
        addne r1,r1,#15
        strne r1,[sp,#76]

        ; Super Luck: +10% (native SUPER_LUCK_CRIT_RATE_BOOST).
        mov r0,r4
        mov r1,#0x58                 ; ABILITY_SUPER_LUCK
        bl AbilityIsActiveVeneer
        cmp r0,#0
        ldrne r1,[sp,#76]
        addne r1,r1,#10
        strne r1,[sp,#76]

        ldr r1,[sp,#76]
        cmp r1,#0
        ble @@no_critical
        mov r0,#100
        bl DungeonRandInt
        ldr r1,[sp,#76]
        cmp r0,r1
        bge @@no_critical

    @@critical_hit:
        mov r6,#1
        ; Sniper: critical x2 instead of usual critical x1.5.
        mov r0,r4
        mov r1,#0x5D                 ; ABILITY_SNIPER
        bl AbilityIsActiveVeneer
        cmp r0,#0
        moveq r1,#0x180             ; Normal critical x1.5
        movne r1,#0x200             ; Sniper critical x2
        add r0,sp,#40
        bl FixedPoint32To64
        add r0,sp,#32
        mov r1,r0
        add r2,sp,#40
        bl MultiplyFixedPoint64

    @@no_critical:
        ; Convert AFTER STAB, external multiplier and critical.
        add r0,sp,#32
        bl FixedPoint64ToInt
        cmp r0,#1
        movlt r0,#1
        mov r9,r0

        ; Same original native-style damage variance, AFTER critical.
        ldr r0,=0x4000
        bl DungeonRandInt
        add r0,r0,#0xE000
        umull r1,r2,r9,r0
        mov r9,r1,lsr #16
        orr r9,r9,r2,lsl #16
        cmp r9,#1
        movlt r9,#1

        mov r0,r9
        mov r1,r6
        b @@end

    @@minimum:
        mov r0,#1
        mov r1,#0                     ; No critical on fallback

    @@end:
        add sp,sp,#96
        pop {r4-r10,pc}

.pool