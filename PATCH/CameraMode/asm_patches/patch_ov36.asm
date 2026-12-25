.org 0x23A7080+0x31F70+0x130
.area 0x2B0
CustomSelectPress:
	push	{r4, r5, r6, r7, r8, r9, r10, r11, lr}
	ldr	r8, [pc, #576]	; 23daa3c ; <CustomSelectPress+0x24c>
	sub	sp, sp, #204	; 0xcc
	ldr	r3, [r8]
	add	r3, r3, #106496	; 0x1a000
	ldr	r4, [r3, #556]	; 0x22c
	ldrb	r3, [r4, #37]	; 0x25
	cmp	r3, #255	; 0xff
	bne	label_0 ; <CustomSelectPress+0x2c>
label_1:
	add	sp, sp, #204	; 0xcc
	pop	{r4, r5, r6, r7, r8, r9, r10, r11, pc}
label_0:
	mov	r1, #1
	mov	r0, r4
	bl	IsMonsterVisuallyImpaired ; <IsMonsterVisuallyImpaired>
	subs	r5, r0, #0
	bne	label_1 ; <CustomSelectPress+0x24>
	add	r11, sp, #16
	mov	r2, #184	; 0xb8
	mov	r1, r4
	mov	r0, r11
	str	r5, [sp, #12]
	bl	Memcpy32 ; <Memcpy32>
	ldrb	r9, [sp, #53]	; 0x35
	strb	r5, [sp, #48]	; 0x30
	bl	HideTileGrid ; <HideTileGrid>
	mov	r2, #31
	mov	r1, #256	; 0x100
	ldr	r0, [pc, #476]	; 23daa40 ; <CustomSelectPress+0x250>
	bl	PlaySe ; <PlaySe>
	mov	r2, #1
	mov	r0, r5
	ldr	r1, [pc, #464]	; 23daa44 ; <CustomSelectPress+0x254>
	bl	DisplayMessage2 ; <DisplayMessage2>
	mov	r3, #1
	ldr	r2, [r8]
	mov	r1, r5
	add	r2, r2, #106496	; 0x1a000
	str	r11, [r2, #556]	; 0x22c
	add	r0, sp, #20
	mov	r2, r3
	bl	DrawTileGrid ; <DrawTileGrid>
	ldrb	r3, [sp, #12]
	tst	r3, #2
	bne	label_2 ; <CustomSelectPress+0x210>
	ldr	r10, [pc, #416]	; 23daa48 ; <CustomSelectPress+0x258>
	str	r4, [sp]
	b	label_3 ; <CustomSelectPress+0xf0>
label_9:
	cmp	r4, #1
	movgt	r6, r10
	subgt	r4, r4, #1
	ble	label_4 ; <CustomSelectPress+0x1f8>
label_10:
	mov	r1, r5
	mov	r0, r4
	bl	GetTileSafe ; <GetTileSafe>
	ldrb	r3, [r0, #7]
	cmp	r3, r9
	beq	label_5 ; <CustomSelectPress+0x168>
label_12:
	ldrb	r3, [sp, #12]
	tst	r3, #2
	bne	label_6 ; <CustomSelectPress+0x20c>
label_3:
	mov	r0, #0
	ldrsh	r4, [sp, #20]
	ldrsh	r5, [sp, #22]
	bl	AdvanceFrame ; <AdvanceFrame>
	mov	r0, #0
	add	r1, sp, #12
	bl	GetHeldButtons ; <GetHeldButtons>
	ldrb	r3, [sp, #12]
	tst	r3, #64	; 0x40
	beq	label_7 ; <CustomSelectPress+0x14c>
	cmp	r5, #1
	movgt	r7, r10
	subgt	r5, r5, #1
	ble	label_8 ; <CustomSelectPress+0x1e4>
label_11:
	tst	r3, #32
	bne	label_9 ; <CustomSelectPress+0xbc>
	cmp	r4, #30
	movgt	r6, #0
	movle	r6, #1
	ands	r6, r6, r3, lsr #4
	movne	r6, #1024	; 0x400
	addne	r4, r4, #1
	b	label_10 ; <CustomSelectPress+0xcc>
label_7:
	cmp	r5, #54	; 0x36
	movgt	r7, #0
	movle	r7, #1
	ands	r7, r7, r3, lsr #7
	movne	r7, #1024	; 0x400
	addne	r5, r5, #1
	b	label_11 ; <CustomSelectPress+0x128>
label_5:
	ldrb	r3, [r0, #1]
	tst	r3, #32
	bne	label_12 ; <CustomSelectPress+0xe4>
	orrs	r3, r6, r7
	beq	label_12 ; <CustomSelectPress+0xe4>
	bl	HideTileGrid ; <HideTileGrid>
	mov	r2, #31
	mov	r1, #256	; 0x100
	ldr	r0, [pc, #204]	; 23daa4c ; <CustomSelectPress+0x25c>
	bl	PlaySe ; <PlaySe>
	mov	r3, #6
	str	r4, [sp, #4]
	mov	r4, r3
label_13:
	mov	r2, r7
	mov	r1, r6
	mov	r0, r11
	bl	MoveEntityGraphically ; <MoveEntityGraphically>
	mov	r0, #0
	bl	AdvanceFrame ; <AdvanceFrame>
	subs	r4, r4, #1
	bne	label_13 ; <CustomSelectPress+0x19c>
	mov	r3, r4
	mov	r1, r3
	mov	r3, #1
	ldr	r4, [sp, #4]
	mov	r2, r3
	add	r0, sp, #20
	strh	r4, [sp, #20]
	strh	r5, [sp, #22]
	bl	DrawTileGrid ; <DrawTileGrid>
	b	label_12 ; <CustomSelectPress+0xe4>
label_8:
	tst	r3, #128	; 0x80
	moveq	r7, #0
	movne	r7, #1024	; 0x400
	addne	r5, r5, #1
	b	label_11 ; <CustomSelectPress+0x128>
label_4:
	ands	r3, r3, #16
	moveq	r6, r3
	movne	r6, #1024	; 0x400
	addne	r4, r4, #1
	b	label_10 ; <CustomSelectPress+0xcc>
label_6:
	ldr	r4, [sp]
label_2:
	mov	r5, #10
	mov	r2, #31
	mov	r1, #256	; 0x100
	ldr	r0, [pc, #60]	; 23daa50 ; <CustomSelectPress+0x260>
	bl	PlaySe ; <PlaySe>
	bl	HideTileGrid ; <HideTileGrid>
	ldr	r3, [r8]
	add	r3, r3, #106496	; 0x1a000
	str	r4, [r3, #556]	; 0x22c
label_14:
	mov	r0, #0
	bl	AdvanceFrame ; <AdvanceFrame>
	subs	r5, r5, #1
	bne	label_14 ; <CustomSelectPress+0x234>
	add	sp, sp, #204	; 0xcc
	pop	{r4, r5, r6, r7, r8, r9, r10, r11, pc}
	.word	DUNGEON_PTR
	.word	0x00003f06
	.word	TEXT_STRING_ID
	.word	0xfffffc00
	.word	0x00003f05
	.word	0x00003f03
.endarea
