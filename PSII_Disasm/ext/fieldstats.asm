; =============================================================================
; field_stats: a field-menu entry, Stats, below Bestiary, and what the port
; counts for it.
;
; The port keeps the counts beside the save and draws the screen
; (climatrol/stats.c, statscreen.c); the slot events are the bestiary's. The
; game writes: a battle entered (BM_BattleStart), won (loc_F134), escaped
; (Run_EventIndex_RunSuccessful: Retreat and SHINB), lost (loc_F266: a game
; over, not Nei's fall to Neifirst), a step (SearchEncounter_MarkMoved: the
; leader or the Jet Scooter starting a tile) and the meseta a victory paid
; (loc_F308). On other hardware the registers are not there.
; =============================================================================
	if field_stats
	if (field_map==0)||(search_encounter_fix==0)
	error "field_stats needs field_map and search_encounter_fix"
	endif

ST_EVENT	= $A15022		; write: ST_ENTERED ... ST_LOST
ST_STEP		= $A15024		; write: one step
ST_MESETA	= $A15026		; write a long: meseta won
ST_SCREEN	= $A1502A		; write: show the statistics

ST_ENTERED	= 1
ST_WON		= 2
ST_RETREATED	= 3
ST_LOST		= 4

; The hooks in ps2.asm: each is a jsr in the place of one six-byte instruction,
; so no stock code moves, and does that instruction after its report.
STH_Won:
	move.w	#ST_WON, (ST_EVENT).l
	move.w	#$1E, ($FFFFCC94).w
	rts

STH_Lost:
	move.w	#ST_LOST, (ST_EVENT).l
	move.b	#ScreenID_Sega, (game_screen).w
	rts

STH_Retreated:
	move.w	#ST_RETREATED, (ST_EVENT).l
	move.b	#ScreenID_Level, (game_screen).w
	rts

STH_Reward:				; d0 = the meseta just won
	move.l	d0, (ST_MESETA).l
	move.w	#0, ($FFFFC602).w
	rts

; (MAC_MenuEntry; d1 = event_routine, from 1)
ST_MenuEntry:
	cmpi.w	#1, d1
	bne.s	+
	move.w	#1, (ST_SCREEN).l
	jmp	(CloseAllWindows).l
+
	rts
	endif
