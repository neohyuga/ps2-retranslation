; =============================================================================
; player_options: settings chosen at run time, saved with the game, on top of
; the Options window's (ext/options.asm).
;
; They share OPT_FLASH ($C69A), whose bit 0 is Damage Flash. A zero byte is
; the edition's behaviour without them, so older saves read unchanged:
;	bit 1		1: walking at the stock speed (0: 2x)
;	bit 2		1: the stock dead-zone camera (0: centred)
;	bit 3		1: three flashes on a hit (0: one)
;	bits 4-5	rewards: 0 x1, 1 x2, 2 x3
; Each hook in ps2.asm is the size of the instruction it replaces.
; =============================================================================
	if player_options
	if (fast_walking==0)|(centered_camera==0)|(fast_battles==0)|(field_options==0)|(battle_macros==0)
	error "player_options needs fast_walking, centered_camera, fast_battles, field_options and battle_macros"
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
	dc.b	3, 0, 1, 2, 0, 0, 0, 0		; Rewards: 1 2 3

; d4 = the setting: draw its value.
PO_DrawSetting:
	movem.l	d0/a0, -(sp)
	move.w	d4, d0
	lsl.w	#3, d0
	lea	(PO_Rows).l, a0
	cmpi.b	#$FF, 1(a0,d0.w)
	movem.l	(sp)+, d0/a0		; (movem keeps the flags)
	beq.w	OPT_DrawFlash
	bra.w	OPT_DrawRow

; d4 = a setting from 3 up: d0 = its value, the choice's index in the window.
PO_Get:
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
+
	lsr.w	#PO_REWARD_SHIFT, d0
	andi.w	#3, d0
	cmpi.w	#3, d0
	bcs.s	+
	moveq	#0, d0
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
	move.w	d1, -(sp)
	move.w	d0, d1
	lsl.w	#PO_REWARD_SHIFT, d1
	andi.b	#~($03<<PO_REWARD_SHIFT)&$FF, (PO_FLAGS).w
	or.b	d1, (PO_FLAGS).w
	move.w	(sp)+, d1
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

; The enemy record's EXP and meseta as it is copied to RAM, times the setting
; (the most, $36F5 EXP x 3, still fits a word).
PO_Rewards:
	move.w	(a1)+, d1
	bsr.s	PO_Multiply
	move.w	d1, $C(a6)
	move.w	(a1)+, d1
	bsr.s	PO_Multiply
	move.w	d1, $A(a6)
	rts

PO_Multiply:				; d1 x the Rewards setting
	movem.w	d0/d2, -(sp)
	move.b	(PO_FLAGS).w, d0
	lsr.b	#PO_REWARD_SHIFT, d0
	andi.b	#3, d0
	cmpi.b	#1, d0
	bne.s	+
	add.w	d1, d1
+
	cmpi.b	#2, d0
	bne.s	+
	move.w	d1, d2
	add.w	d1, d1
	add.w	d2, d1
+
	movem.w	(sp)+, d0/d2
	rts

; loc_F27E: d0 = the EXP pool / d2 living members, as a word. A tripled pool
; with one member left can pass the divu; pay the most it can say instead.
PO_DivExp:
	divu.w	d2, d0
	bvc.s	+
	moveq	#-1, d0
+
	andi.l	#$FFFF, d0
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
; writes the player's own choice there when it loads it (psii/patch.c).
PO_NewGame:
	move.b	(PO_Defaults).l, (OPT_BATTLE).w
	move.b	(PO_Defaults+1).l, (OPT_MESSAGE).w
	move.b	(PO_Defaults+2).l, (PO_FLAGS).w
	rts

	even
PO_Defaults:
	dc.b	0, 0, 0, 0
	endif
