; =============================================================================
; player_options: settings chosen at run time, saved with the game, on top of
; the Options window's (ext/options.asm).
;
; They share OPT_FLASH ($C69A), whose bit 0 is Damage Flash. A zero byte is
; the edition's behaviour without them, so older saves read unchanged:
;	bit 1		1: walking at the stock speed (0: 2x)
;	bit 2		1: the stock dead-zone camera (0: centred)
;	bit 3		1: three flashes on a hit (0: one)
;	bits 4-5	the old Rewards setting: 0 x1, 1 x2, 2 x3
; PO_REWARDS ($C69B) holds the EXP multiplier - 1 in its high four bits and the
; Meseta multiplier - 1 in its low four (1x to 10x). While it is zero, both are
; the old Rewards value, so those saves keep it; setting either moves both here
; and clears bits 4-5.
; PO_RATE ($C7E0) is the Encounters setting. Bits 0-2: 0 is 100%, 1 200%,
; 2 0%, 3 25%, 4 50% (anything else reads as 100%). Bits 6-7 count the steps
; for 25% and 50%. Bit 3: Usable Gear off (equipment the owner of an
; inventory can wear is otherwise yellow in the item lists).
; Each hook in ps2.asm is the size of the instruction it replaces.
; =============================================================================
	if player_options
	if (fast_walking==0)|(centered_camera==0)|(fast_battles==0)|(field_options==0)|(battle_macros==0)|(search_encounter_fix==0)
	error "player_options needs fast_walking, centered_camera, fast_battles, field_options, battle_macros and search_encounter_fix"
	endif
	if (shop_equip_compare==0)|(vwf_windows==0)
	error "player_options' yellow gear needs shop_equip_compare and vwf_windows"
	endif
	if double_rewards
	error "player_options replaces double_rewards: set it to 0"
	endif

; The window's rows: choices, then a digit row's glyphs (0 is "1"). On/Off
; rows have no glyphs (their first is $FF). 8 bytes each.
PO_Rows:
	dc.b	5, 0, 1, 2, 3, 4, 0, 0		; Battle Speed
	dc.b	5, 0, 1, 2, 3, 4, 0, 0		; Message Speed
	dc.b	2, $FF, 0, 0, 0, 0, 0, 0	; Damage Flash
	dc.b	2, 0, 1, 0, 0, 0, 0, 0		; Walk Speed: 1 2
	dc.b	2, $FF, 0, 0, 0, 0, 0, 0	; Center View
	dc.b	2, 0, 2, 0, 0, 0, 0, 0		; Hit Flashes: 1 3
	dc.b	10, $FE, 0, 0, 0, 0, 0, 0	; EXP: 1x to 10x, one value shown
	dc.b	10, $FE, 0, 0, 0, 0, 0, 0	; Meseta
	dc.b	5, $FE, 0, 0, 0, 0, 0, 0	; Encounters: 0% to 200%, one value shown
	dc.b	2, $FF, 0, 0, 0, 0, 0, 0	; Usable Gear
	dc.b	2, $FF, 0, 0, 0, 0, 0, 0	; Item Info
	dc.b	2, $FF, 0, 0, 0, 0, 0, 0	; Tech Info

; d4 = the setting: draw its value.
PO_DrawSetting:
	movem.l	d0/a0, -(sp)
	move.w	d4, d0
	lsl.w	#3, d0
	lea	(PO_Rows).l, a0
	cmpi.b	#$FE, 1(a0,d0.w)
	beq.s	+
	cmpi.b	#$FF, 1(a0,d0.w)
	movem.l	(sp)+, d0/a0		; (movem keeps the flags)
	beq.w	OPT_DrawFlash
	bra.w	OPT_DrawRow
+
	movem.l	(sp)+, d0/a0
	cmpi.w	#8, d4
	beq.w	PO_DrawRate
	bra.w	PO_DrawMult

; d4 = a setting from 3 up: d0 = its value, the choice's index in the window.
PO_Get:
	cmpi.w	#9, d4
	bcc.w	PO_GetOnOff
	cmpi.w	#8, d4
	beq.w	PO_GetRate
	cmpi.w	#6, d4
	bcc.s	PO_GetMult
	moveq	#0, d0
	move.b	(PO_FLAGS).w, d0
	cmpi.w	#3, d4
	bne.s	+
	lsr.w	#PO_WALK_1X, d0		; the choices are 1, 2
	andi.w	#1, d0
	eori.w	#1, d0
	rts
+
	cmpi.w	#4, d4
	bne.s	+
	lsr.w	#PO_CAM_STOCK, d0	; On, Off
	andi.w	#1, d0
	rts
+
	cmpi.w	#5, d4
	bne.s	+
	lsr.w	#PO_FLASH_3, d0		; 1, 3
	andi.w	#1, d0
	rts
+					; (6 and 7 fall through)

; d4 = 6 (EXP) or 7 (Meseta): d0 = the multiplier - 1, 0-9.
PO_GetMult:
	bsr.s	PO_RewardByte
	cmpi.w	#7, d4
	beq.s	+
	lsr.w	#4, d0
+
	andi.w	#$0F, d0
	cmpi.w	#9, d0
	bls.s	+
	moveq	#0, d0
+
	rts

; d0 = both multipliers as PO_REWARDS holds them, or from the old setting.
PO_RewardByte:
	moveq	#0, d0
	move.b	(PO_REWARDS).w, d0
	bne.s	++
	move.b	(PO_FLAGS).w, d0
	lsr.w	#PO_REWARD_SHIFT, d0
	andi.w	#3, d0
	cmpi.w	#3, d0
	bne.s	+
	moveq	#0, d0
+
	mulu.w	#$11, d0
+
	rts

; Damage Flash: d0 = 0 On, 1 Off.
PO_SetFlash:
	bclr	#0, (PO_FLAGS).w
	tst.w	d0
	beq.s	+
	bset	#0, (PO_FLAGS).w
+
	rts

; d4 = a setting from 3 up, d0 = its new value.
PO_Set:
	cmpi.w	#9, d4
	bcc.w	PO_SetOnOff
	cmpi.w	#8, d4
	beq.w	PO_SetRate
	cmpi.w	#3, d4
	bne.s	+++
	tst.w	d0
	beq.s	+
	bclr	#PO_WALK_1X, (PO_FLAGS).w
	beq.s	++
	bra.w	PO_TrailFaster
+
	bset	#PO_WALK_1X, (PO_FLAGS).w
	bne.s	+
	bra.w	PO_TrailSlower
+
	rts
+
	cmpi.w	#4, d4
	bne.s	+
	bclr	#PO_CAM_STOCK, (PO_FLAGS).w
	tst.w	d0
	beq.s	++
	bset	#PO_CAM_STOCK, (PO_FLAGS).w
	rts
+
	cmpi.w	#5, d4
	bne.s	++
	bclr	#PO_FLASH_3, (PO_FLAGS).w
	tst.w	d0
	beq.s	+
	bset	#PO_FLASH_3, (PO_FLAGS).w
+
	rts
+
	movem.w	d0-d1, -(sp)
	move.w	d0, d1
	bsr.w	PO_RewardByte
	cmpi.w	#7, d4
	beq.s	+
	andi.b	#$0F, d0
	lsl.b	#4, d1
	bra.s	++
+
	andi.b	#$F0, d0
+
	or.b	d1, d0
	move.b	d0, (PO_REWARDS).w
	andi.b	#~($03<<PO_REWARD_SHIFT)&$FF, (PO_FLAGS).w
	movem.w	(sp)+, d0-d1
	rts

; ---------------------------------------------------------------------------
; Encounters. d0 = the choice, 0-4: 0%, 25%, 50%, 100%, 200%.
; ---------------------------------------------------------------------------
PO_GetRate:
	moveq	#7, d0
	and.b	(PO_RATE).w, d0
	cmpi.w	#4, d0
	bls.s	+
	moveq	#0, d0
+
	move.b	PO_RateChoice(pc,d0.w), d0
	rts
PO_RateChoice:				; the saved value's choice
	dc.b	3, 4, 0, 1, 2
PO_RateValue:				; the choice's saved value
	dc.b	2, 3, 4, 0, 1
	even

PO_SetRate:
	andi.b	#$F8, (PO_RATE).w	; bits 3-7 are others'
	move.w	d1, -(sp)
	move.b	PO_RateValue(pc,d0.w), d1
	or.b	d1, (PO_RATE).w
	move.w	(sp)+, d1
	rts

; The On/Off rows kept in PO_RATE: d4 = 9 Usable Gear (bit 3), 10 Item Info
; (bit 4), 11 Tech Info (bit 5); a set bit is Off. d0 = 0 On, 1 Off.
PO_GetOnOff:
	move.w	d4, d0
	subi.w	#9-PO_GEAR_OFF, d0
	btst	d0, (PO_RATE).w
	sne	d0
	andi.w	#1, d0
	rts
PO_SetOnOff:
	movem.w	d0-d1, -(sp)
	move.w	d4, d1
	subi.w	#9-PO_GEAR_OFF, d1
	bclr	d1, (PO_RATE).w
	tst.w	d0
	beq.s	+
	bset	d1, (PO_RATE).w
+
	movem.w	(sp)+, d0-d1
	rts

; loc_F96C: an item's name (as WT_LoopA3: a3 = its record, a1 = the art, d3 =
; the row). In a character's inventory (a2 = the item's byte, past the record's
; count at $27) equipment that would be an upgrade for that character (attack
; for a weapon, defense for the rest) is a yellow run; in the weapon and armor
; shops' list, one that would raise the shop's stat for someone in the party
; (an up mark in "Can equip").
PO_ItemName:
	tst.w	d3
	beq.w	PO_ItemPlain		; the row above the letters holds no run
	btst	#PO_GEAR_OFF, (PO_RATE).w
	bne.w	PO_ItemPlain
	movem.l	d0/d3, -(sp)
	move.w	a1, d0			; the store's list (its art)?
	subi.w	#(window_art_buffer+WinArt_StoreInventory-DynamicWindowsStart)&$FFFF, d0
	cmpi.w	#WinArt_ProfileCharList-WinArt_StoreInventory, d0
	bcs.s	PO_ItemStore
	move.l	a2, d0
	subi.w	#character_data_buffer&$FFFF, d0
	cmpi.w	#8*$40, d0
	bcc.s	+			; not a character's record
	move.w	d0, d3
	andi.w	#$3F, d0
	cmpi.w	#$28, d0
	bcs.s	+			; not the inventory
	tst.b	(a2)
	bmi.s	+			; equipped
	lsr.w	#6, d3			; the character
	moveq	#$7F, d0
	and.b	(a2), d0
	movem.l	d1-d7/a0-a6, -(sp)
	jsr	(SH_Mark).l		; d2 = 2: an upgrade
	cmpi.w	#2, d2
	movem.l	(sp)+, d1-d7/a0-a6
	bne.s	+
PO_ItemYellow:
	movem.l	(sp)+, d0/d3
	movem.l	d0/d3-d7/a0, -(sp)
	movea.l	a3, a0
	move.w	#WT_RUN_KIND_TEXT+WT_RUN_INK*PO_GEAR_INK, d5
	jsr	(WT_Loop).l
	adda.w	d4, a3
	movem.l	(sp)+, d0/d3-d7/a0
	moveq	#-1, d2
	rts
+
	movem.l	(sp)+, d0/d3
PO_ItemPlain:
	jmp	(WT_LoopA3).l

; The store's list: a3 = the item's record.
PO_ItemStore:
	cmpi.b	#ScreenID_Building, (game_screen).w
	bne.s	PO_ItemStorePlain
	cmpi.w	#SH_WEAPONS, (building_index).w
	beq.s	+
	cmpi.w	#SH_ARMOR, (building_index).w
	bne.s	PO_ItemStorePlain
+
	movem.l	d1-d7/a0-a6, -(sp)
	move.l	a3, d0
	sub.l	#InventoryData, d0
	lsr.l	#4, d0			; the item
	lea	(party_member_id).w, a0
	move.w	(party_members_num).w, d7
	andi.w	#3, d7
-
	move.w	(a0)+, d3
	andi.w	#7, d3
	jsr	(SH_Mark).l		; d2 = 2: an upgrade
	cmpi.w	#2, d2
	beq.s	+
	dbf	d7, -
	movem.l	(sp)+, d1-d7/a0-a6
PO_ItemStorePlain:
	movem.l	(sp)+, d0/d3
	bra.s	PO_ItemPlain
+
	movem.l	(sp)+, d1-d7/a0-a6
	bra.s	PO_ItemYellow

; The step's encounter roll (search_encounter_fix lands here, then in
; SearchEncounter_Continue: the stock counter and roll). The rate is applied to
; the number of rolls, not to their odds: the odds climb with the counter, so
; doubling them would give only about 1.4 times the battles. 200% rolls twice
; a step; 50% and 25% on every second and fourth step; 0% never.
PO_Encounter:
	bsr.w	PO_GetRate
	cmpi.w	#3, d0
	beq.s	PO_Roll			; 100%
	bhi.s	PO_RollTwice
	tst.w	d0
	beq.s	PO_NoRoll		; 0%
	addi.b	#$40, (PO_RATE).w	; the step count, bits 6-7
	moveq	#$40, d1		; 50%: bit 6
	cmpi.w	#2, d0
	beq.s	+
	moveq	#-$40, d1		; 25%: both
+
	and.b	(PO_RATE).w, d1
	bne.s	PO_NoRoll
PO_Roll:
	jmp	(SearchEncounter_Continue).l
PO_RollTwice:
	jsr	(SearchEncounter_Continue).l
	cmpi.b	#ScreenID_Battle, (game_screen).w
	bne.s	PO_Roll
PO_NoRoll:
	rts

; d4 = 8: the rate in yellow, "0%" to "200%", at the first choice.
PO_DrawRate:
	movem.l	d0-d5/a0/a2-a3, -(sp)
	bsr.w	PO_GetRate
	lsl.w	#2, d0
	lea	-8(sp), sp		; the four cells
	move.l	PO_RateCells(pc,d0.w), d0
	moveq	#0, d3
-
	rol.l	#8, d0
	moveq	#0, d1
	move.b	d0, d1
	move.w	#$8500|$26, d2		; blank
	cmpi.b	#$FF, d1
	beq.s	+
	move.w	#$8000|OPT_TILE, d2
	add.w	d1, d2
+
	move.w	d3, d1
	add.w	d1, d1
	move.w	d2, (sp,d1.w)
	addq.w	#1, d3
	cmpi.w	#4, d3
	bcs.s	-
	moveq	#4, d5
	bra.s	PO_DrawCells
PO_RateCells:				; glyphs: 0-9 digits, 11 the %, $FF blank
	dc.b	0, 11, $FF, $FF
	dc.b	2, 5, 11, $FF
	dc.b	5, 0, 11, $FF
	dc.b	1, 0, 0, 11
	dc.b	2, 0, 0, 11

; d4 = 6 or 7: the multiplier in yellow, "4x" or "10x", at the first choice.
PO_DrawMult:
	movem.l	d0-d5/a0/a2-a3, -(sp)
	bsr.w	PO_GetMult
	move.w	d0, d5
	addq.w	#1, d5			; 1-10
	lea	-8(sp), sp		; the cells: three used
	cmpi.w	#10, d5
	beq.s	+
	addi.w	#$8000|OPT_TILE, d5
	move.w	d5, (sp)
	move.w	#$8000|(OPT_TILE+10), 2(sp)	; x
	move.w	#$8500|$26, 4(sp)		; blank
	bra.s	++
+
	move.w	#$8000|(OPT_TILE+1), (sp)
	move.w	#$8000|OPT_TILE, 2(sp)
	move.w	#$8000|(OPT_TILE+10), 4(sp)
+
	moveq	#3, d5

; d4 = the setting, d5 = how many of the cells on the stack (8 bytes) to write.
; Frees them and returns from PO_DrawMult or PO_DrawRate.
PO_DrawCells:
	lea	($FFFFDF00).w, a0	; the window's entry: the top-left cell's address
	move.w	(current_active_objects_num).w, d0
	subq.w	#1, d0
	andi.w	#$F, d0
	lsl.w	#4, d0
	move.w	(a0,d0.w), d2
	add.w	d4, d4
	addq.w	#OPT_ENTRY0, d4		; the art row
	lsl.w	#7, d4
	add.w	d4, d2
	andi.w	#$EFFF, d2
	lea	(vdp_control_port).l, a2
	lea	(vdp_data_port).l, a3
	movea.l	sp, a0
	move	sr, -(sp)
	move	#$2700, sr
	moveq	#0, d3
-
	move.w	d3, d1			; its column: the left border, then the art's
	addi.w	#OPT_DIGIT+1, d1
	add.w	d1, d1
	move.w	d2, d0
	andi.w	#$FF80, d0
	add.w	d2, d1
	andi.w	#$7F, d1		; across the plane's edge
	or.w	d1, d0
	move.w	d0, (a2)
	move.w	#3, (a2)
	move.w	(a0)+, (a3)
	addq.w	#1, d3
	cmp.w	d5, d3
	bcs.s	-
	move	(sp)+, sr
	lea	8(sp), sp
	movem.l	(sp)+, d0-d5/a0/a2-a3
	rts

; The followers read the leader's history a fixed number of entries back: 8 at
; 2x, 16 at 1x (per follower). The entries already written are spaced for the
; old speed, so respace them, or the line would jump until it had walked again.
; To 2x: the entry k back is the old one 2k back. To 1x: the old one (k+1)/2.
PO_TrailFaster:
	movem.l	d0-d4/a0-a1, -(sp)
	moveq	#1, d3			; faster
	bra.s	PO_Respace
PO_TrailSlower:
	movem.l	d0-d4/a0-a1, -(sp)
	moveq	#0, d3
PO_Respace:
	lea	-$100(sp), sp
	lea	(PO_HISTORY).w, a0
	movea.l	sp, a1
	moveq	#64-1, d0
-
	move.l	(a0)+, (a1)+
	dbf	d0, -
	lea	(PO_HISTORY).w, a0
	movea.l	sp, a1
	moveq	#1, d0			; k, entries back from the next one
-
	move.w	d0, d1
	tst.w	d3
	beq.s	+
	add.w	d1, d1
	cmpi.w	#63, d1
	bls.s	++
	moveq	#63, d1
	bra.s	++
+
	addq.w	#1, d1
	lsr.w	#1, d1
+
	lsl.w	#2, d1
	move.w	(PO_HISTORY_AT).w, d2
	sub.w	d1, d2
	andi.w	#$FF, d2		; from
	move.w	d0, d4
	lsl.w	#2, d4
	neg.w	d4
	add.w	(PO_HISTORY_AT).w, d4
	andi.w	#$FF, d4		; to
	move.l	(a1,d2.w), (a0,d4.w)
	addq.w	#1, d0
	cmpi.w	#64, d0
	bcs.s	-
	lea	$100(sp), sp
	movem.l	(sp)+, d0-d4/a0-a1
	rts

; ---------------------------------------------------------------------------
; Walking (CharSprites, loc_3956): each in place of one move.w.
; ---------------------------------------------------------------------------
PO_WalkImm macro imm2x, imm1x, dest
	btst	#PO_WALK_1X, (PO_FLAGS).w
	bne.s	+
	move.w	#imm2x, dest
	rts
+
	move.w	#imm1x, dest
	rts
	endm
PO_SpeedUp:
	PO_WalkImm -2, -1, $18(a0)
PO_SpeedDown:
	PO_WalkImm 2, 1, $18(a0)
PO_SpeedLeft:
	PO_WalkImm -2, -1, $14(a0)
PO_SpeedRight:
	PO_WalkImm 2, 1, $14(a0)
PO_StepFrames:
	PO_WalkImm 7, $F, $28(a0)
PO_ScrollUp:
	PO_WalkImm -2, -1, ($FFFFF724).w
PO_ScrollDown:
	PO_WalkImm 2, 1, ($FFFFF724).w
PO_ScrollLeft:
	PO_WalkImm -2, -1, ($FFFFF726).w
PO_ScrollRight:
	PO_WalkImm 2, 1, ($FFFFF726).w
PO_AlarmTimer:				; the Gaira alarm keeps pace with the walk
	PO_WalkImm $384, $708, (demo_timer).w

; The camera's thresholds: each in place of one cmpi.w, and returns its flags.
PO_CamImm macro immmid, immedge, src
	btst	#PO_CAM_STOCK, (PO_FLAGS).w
	bne.s	+
	cmpi.w	#immmid, src
	rts
+
	cmpi.w	#immedge, src
	rts
	endm
PO_CamTop:
	PO_CamImm $108, $C8, $1E(a0)
PO_CamBottom:
	PO_CamImm $108, $118, $1E(a0)
PO_CamLeft:
	PO_CamImm $128, $D8, $20(a0)
PO_CamRight:
	PO_CamImm $128, $168, $20(a0)

; loc_3308: the hurt timer, one flash or three.
PO_HurtTimer:
	btst	#PO_FLASH_3, (PO_FLAGS).w
	bne.s	+
	move.w	#$10, $30(a2)		; one (veo)
	rts
+
	move.w	#$30, $30(a2)
	rts

; ---------------------------------------------------------------------------
; Victory: the multipliers are applied to the battle's totals, which are longs
; (an enemy record's word would overflow from 5x).
; ---------------------------------------------------------------------------
; d4 = 6 (EXP) or 7 (Meseta): d0 = d1 x that multiplier.
PO_Times:
	move.w	d3, -(sp)
	bsr.w	PO_GetMult
	move.w	d0, d3
	moveq	#0, d0
-
	add.l	d1, d0
	dbf	d3, -
	move.w	(sp)+, d3
	rts

; loc_F27E: d0 = the EXP pool x its multiplier / d2 living members, the whole
; long quotient (two word divides; at 10x a lone survivor's passes $FFFF).
PO_DivExp:
	movem.l	d1/d3-d4, -(sp)
	move.l	d0, d1
	moveq	#6, d4
	bsr.s	PO_Times
	move.l	d0, d1
	clr.w	d1
	swap	d1			; the high word
	divu.w	d2, d1
	move.w	d1, d3			; the quotient's high word
	move.w	d0, d1			; remainder:low word
	divu.w	d2, d1
	move.w	d3, d0
	swap	d0
	move.w	d1, d0
	movem.l	(sp)+, d1/d3-d4
	rts

; loc_F308: add the meseta total x its multiplier, and stop at 99,999,999 (the
; stock victory path has no limit). d0 = the amount won, for the message.
PO_Meseta:
	movem.l	d1/d4, -(sp)
	move.l	(enemy_data_buffer+$34).w, d1
	moveq	#7, d4
	bsr.s	PO_Times
	add.l	d0, (money_owned).w
	cmpi.l	#99999999, (money_owned).w
	bls.s	+
	move.l	#99999999, (money_owned).w
+
	movem.l	(sp)+, d1/d4
	rts

; A number in a message ($C0): the stock conversion stops at six digits, and a
; won EXP share or meseta total can now need seven. d0 = the number.
PO_Digits:
	lea	(DecimalConverReferArray+8).l, a3
	moveq	#5, d1
	cmpi.l	#1000000, d0
	bcs.s	+
	subq.w	#4, a3
	moveq	#6, d1
+
	rts

; BattleScreen's fade-in, 64 steps of one frame: at Battle Speed 1, two steps a
; frame. d5 = the step.
PO_FadeWait:
	bsr.w	OPT_GetBattle
	tst.w	d0
	bne.s	+
	btst	#0, d5
	beq.s	+
	rts
+
	move.b	#$18, (vblank_routine).w
	jmp	(WaitForVBlank).l

; New Game: the settings start at PO_Defaults. It is zero in the ROM; the port
; writes the player's own choice there when it loads it (climatrol/patch.c).
PO_NewGame:
	move.b	(PO_Defaults).l, (OPT_BATTLE).w
	move.b	(PO_Defaults+1).l, (OPT_MESSAGE).w
	move.b	(PO_Defaults+2).l, (PO_FLAGS).w
	move.b	(PO_Defaults+3).l, (PO_REWARDS).w
	rts


; The digits have no x or %: make them after them from these pictures, on the
; 0's background. a0 = the twelve tiles' buffer (kept).
PO_MakeGlyphs:
	movem.l	d0-d4/a0-a2, -(sp)
	moveq	#$0F, d4
	and.b	(a0), d4		; the background colour
	lea	10*32(a0), a1
	lea	PO_XRows(pc), a2
	moveq	#16-1, d0		; x, then %
-
	move.b	(a2)+, d1
	moveq	#8-1, d2		; pixels, the leftmost first
-
	lsl.l	#4, d3
	add.b	d1, d1
	bcs.s	+
	or.b	d4, d3
	bra.s	++
+
	ori.b	#$0C, d3		; yellow
+
	dbf	d2, -
	move.l	d3, (a1)+
	dbf	d0, --
	movem.l	(sp)+, d0-d4/a0-a2
	rts
PO_XRows:
	dc.b	%00000000
	dc.b	%00000000
	dc.b	%00000000
	dc.b	%11000110
	dc.b	%01101100
	dc.b	%00111000
	dc.b	%01101100
	dc.b	%11000110
	dc.b	%00000000		; %
	dc.b	%11000110
	dc.b	%11001100
	dc.b	%00011000
	dc.b	%00110000
	dc.b	%01100110
	dc.b	%11000110
	dc.b	%00000000

	even
PO_Defaults:
	dc.b	0, 0, 0, 0
	endif
