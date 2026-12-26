; =============================================================================
; bestiary: a field-menu entry, Bestiary, below Map, on the map: the enemies the
; party has met in this save slot, ten a page, with the highlighted one's stats
; and how many of it have been defeated.
;
; The counts are not in the save (it is full): the port keeps them beside it
; (climatrol/bestiary.c) and these hooks tell it what happens - an enemy group
; loaded, one defeated, a slot saved, loaded or erased, a new game. Its
; registers are words at BS_PORT; on other hardware they are not there.
;
; Names and stats are read from EnemyNames and EnemyData.
;
; Windows: the details under the list on the stack (the list takes the input),
; redrawn in place, as the macros' view is (ext/macros.asm). Up and down move
; the cursor; left and right turn the page; C shows the enemy's picture, which
; the port draws (climatrol/picture.c), and C or B puts it away. With it up,
; left and right choose its animation (idle, attack, technique). Art in the technique lists' and the
; shops' item list's buffers, never up with these; put back from ROM on
; closing. State in the macro editor's variables, never up with these either.
; =============================================================================
	if bestiary
	if (field_save==0)||(battle_macros==0)
	error "bestiary needs field_save and battle_macros (the field menu, the window hooks)"
	endif

BS_PORT		= $A15000
BSP_MET		= BS_PORT+0		; write: this enemy has been met
BSP_KILL	= BS_PORT+2		; write: one of this enemy was defeated
BSP_SAVE	= BS_PORT+4		; write: the counts now belong to this slot
BSP_LOAD	= BS_PORT+6		; write: the slot's counts are the current ones
BSP_ERASE	= BS_PORT+8		; write: the slot has none
BSP_NEW		= BS_PORT+$A		; write: a new game
BSP_SELECT	= BS_PORT+$C		; write an ID; read: how many defeated
BSP_NTH		= BS_PORT+$E		; write n; read: the ID of the nth enemy met (from 0)
BSP_TOTAL	= BS_PORT+$10		; read: how many enemies have been met
BSP_PICTURE	= BS_PORT+$12		; write: draw this enemy's picture (0: none); read it back
BSP_ANIM	= BS_PORT+$14		; write 1 or -1: the next or previous animation

BS_ID_LIST	= $7E
BS_ID_VIEW	= $7F

BS_PAGE		= MAC_VARS+0		; word: the page shown (from 0)
BS_ROW		= MAC_VARS+2		; word: the row the details show
BS_CHOICE	= MAC_VARS+4		; word: -1 once B leaves
BS_FOCUS	= MAC_VARS+6		; word: the window a redraw gives the input back to

BS_ROWS		= 10
BS_W		= 12			; both windows, inside the borders
BS_H		= 21
BS_LIST_COL	= 12			; beside the menu (columns 1-11)
BS_VIEW_COL	= 26
BS_TOP		= 1
BS_LIST_ART	= window_art_buffer+WinArt_LevelTechList-DynamicWindowsStart
BS_VIEW_ART	= window_art_buffer+WinArt_StoreInventory-DynamicWindowsStart
	if (BS_W*BS_H>WinArt_StrngHPTP-WinArt_LevelTechList)||(BS_W*BS_H>WinArt_ProfileCharList-WinArt_StoreInventory)
	error "bestiary: a window's art does not fit its buffer"
	endif

; ---------------------------------------------------------------------------
; The hooks. Each does what the instructions it replaced did.
; ---------------------------------------------------------------------------
BS_Met:					; loc_8D4: d0 = the enemy ID of a group
	move.w	d0, (BSP_MET).l
	lea	(EnemyData).l, a1
	rts

BS_Killed:				; the death: a1 = the group's count, its ID after it
	move.w	2(a1), (BSP_KILL).l
	subq.w	#1, (a1)
	move.w	#0, (a0)
	rts

BS_Save:				; SaveData: d0 = the slot, then its backup (4-7)
	cmpi.w	#4, d0
	bcc.s	+
	move.w	d0, (BSP_SAVE).l
+
	lea	($200001).l, a0
	rts

BS_Load:				; LoadSavedData: d0 = the slot
	move.w	d0, (BSP_LOAD).l
	lea	($200001).l, a0
	rts

BS_Erased:				; after Erase's SaveData
	move.w	($FFFFDEBC).w, (BSP_ERASE).l
	addq.w	#1, (event_routine).w
	rts

; ---------------------------------------------------------------------------
; The entry's routines (MAC_MenuEntry; d1 = event_routine, from 1).
; ---------------------------------------------------------------------------
BS_MenuEntry:
	cmpi.w	#1, d1
	beq.s	BS_Open
	cmpi.w	#2, d1
	beq.s	BS_Leave
	rts

BS_Open:
	clr.w	(BS_PAGE).w
	clr.w	(BS_ROW).w
	clr.w	(BS_CHOICE).w
	clr.w	(BS_FOCUS).w
	move.w	#0, (BSP_PICTURE).l
	move.l	#(BS_ID_VIEW<<16)|BS_ID_LIST, (window_index).w
	move.w	#2, (event_routine).w
	rts

BS_Leave:				; B: the art back, the windows closed
	tst.w	(BS_CHOICE).w
	bpl.s	+
	movem.l	d0/a0-a1, -(sp)
	move.w	#0, (BSP_PICTURE).l
	lea	(BS_LIST_ART).w, a1
	move.w	#BS_W*BS_H, d0
	jsr	(PM_ForgetRuns).l
	lea	(WinArt_LevelTechList).l, a0
	bsr.w	MAC_Restore
	lea	(BS_VIEW_ART).w, a1
	jsr	(PM_ForgetRuns).l
	lea	(WinArt_StoreInventory).l, a0
	bsr.w	MAC_Restore
	movem.l	(sp)+, d0/a0-a1
	move.w	#$8002, (window_index).w
	move.w	#WinID_PlayerMenu, (window_index_saved).w
	move.w	#2, (window_routine).w
	move.w	#1, (event_routine).w
+
	rts

; ---------------------------------------------------------------------------
; The records (BattleBox_Record: d0 = the window ID, a1 = the base) and the
; routines (PM_Dispatch: d1 = 0 queued, 1 drawn, 2 every frame after).
; ---------------------------------------------------------------------------
BS_Record:
	cmpi.w	#BS_ID_LIST, d0
	bcs.s	+
	lea	(BS_Layouts-BS_ID_LIST*8).l, a1
+
	rts
BS_Layouts:
	MAC_Place BS_LIST_COL, BS_TOP
	dc.l	BS_LIST_ART&$FFFFFF
	dc.b	BS_W+1, BS_H-1
	MAC_Place BS_VIEW_COL, BS_TOP
	dc.l	BS_VIEW_ART&$FFFFFF
	dc.b	BS_W+1, BS_H-1

BS_Window:
	cmpi.w	#BS_ID_VIEW, d0
	beq.w	BS_ViewWindow
	bhi.s	BS_Done
	tst.w	d1
	beq.w	BS_ListArt
	subq.w	#1, d1
	bne.s	BS_Input
	bsr.w	BS_PageLast
	moveq	#0, d1
	move.w	#MAC_CursorX(BS_LIST_COL), d1
	move.w	#MAC_CursorY(BS_TOP), d2
	jmp	(LoadCursorInWindows).l
BS_Done:
	rts

; Every frame: B leaves, left and right turn the page, a new row under the
; cursor redraws the details.
BS_Input:
	move.b	(joypad_pressed).w, d0
	btst	#Button_B, d0
	beq.s	++
	tst.w	(BSP_PICTURE).l
	beq.s	+
	bra.w	BS_PicHide
+
	move.w	#-1, (BS_CHOICE).w
	move.b	#SXFID_Selection, (sound_queue).w
	clr.w	(window_index_saved).w
	rts
+
	btst	#Button_C, d0
	beq.s	++
	tst.w	(BSP_PICTURE).l
	bne.w	BS_PicHide
	bsr.w	BS_CursorObj
	moveq	#0, d0
	move.b	$32(a0), d0
	bsr.w	BS_RowID
	tst.w	d0
	beq.s	+
	move.w	d0, (BSP_PICTURE).l
	move.b	#SXFID_Selection, (sound_queue).w
+
	rts
+
	tst.w	(BSP_PICTURE).l
	beq.s	++
	moveq	#-1, d2			; a picture up: its animations
	btst	#ButtonLeft, d0
	bne.s	+
	moveq	#1, d2
	btst	#ButtonRight, d0
	beq.w	BS_Moved
+
	move.w	d2, (BSP_ANIM).l
	move.b	#SXFID_Selection, (sound_queue).w
	rts
+
	moveq	#-1, d2
	btst	#ButtonLeft, d0
	bne.s	+
	moveq	#1, d2
	btst	#ButtonRight, d0
	beq.s	BS_Moved
+
	move.w	(BSP_TOTAL).l, d0	; the pages, round and round
	cmpi.w	#BS_ROWS+1, d0
	bcs.w	BS_Done
	subq.w	#1, d0
	ext.l	d0
	divu.w	#BS_ROWS, d0		; the last page
	move.w	(BS_PAGE).w, d1
	add.w	d2, d1
	bpl.s	+
	move.w	d0, d1
+
	cmp.w	d0, d1
	bls.s	+
	moveq	#0, d1
+
	move.w	d1, (BS_PAGE).w
	move.b	#SXFID_Selection, (sound_queue).w
	bsr.w	BS_PageLast		; the cursor stays on an entry
	bsr.w	BS_CursorObj
	move.b	d0, $33(a0)
	cmp.b	$32(a0), d0
	bcc.s	+
	move.b	d0, $32(a0)
	moveq	#0, d1
	move.b	d0, d1
	lsl.w	#4, d1
	add.w	$2A(a0), d1
	move.w	d1, $E(a0)
+
	moveq	#0, d0
	move.b	$32(a0), d0
	move.w	d0, (BS_ROW).w
	bsr.w	BS_PicFollow
	move.w	#BS_ID_LIST, (BS_FOCUS).w
	move.l	#(((6<<8)|BS_ID_LIST)<<16)|(6<<8)|BS_ID_VIEW, (window_index).w
	rts
BS_Moved:
	bsr.w	BS_CursorObj
	moveq	#0, d0
	move.b	$32(a0), d0
	cmp.w	(BS_ROW).w, d0
	beq.w	BS_Done
	move.w	d0, (BS_ROW).w
	bsr.w	BS_PicFollow
	move.w	#BS_ID_LIST, (BS_FOCUS).w
	move.w	#(6<<8)|BS_ID_VIEW, (window_index).w
	rts

; The picture, if one is up, follows the cursor to row BS_ROW.
BS_PicFollow:
	tst.w	(BSP_PICTURE).l
	beq.s	+
	move.w	(BS_ROW).w, d0
	bsr.w	BS_RowID
	move.w	d0, (BSP_PICTURE).l
+
	rts

BS_PicHide:
	move.w	#0, (BSP_PICTURE).l
	move.b	#SXFID_Selection, (sound_queue).w
	rts

; a0 = the list's cursor (the top window's).
BS_CursorObj:
	move.w	d0, -(sp)
	lea	(object_ram).w, a0
	move.w	(current_active_objects_num).w, d0
	subq.w	#1, d0
	andi.w	#$F, d0
	lsl.w	#6, d0
	adda.w	d0, a0
	move.w	(sp)+, d0
	rts

; d0 = the last row in use on the page shown (0 with nothing met).
BS_PageLast:
	move.w	(BS_PAGE).w, d0
	mulu.w	#BS_ROWS, d0
	neg.w	d0
	add.w	(BSP_TOTAL).l, d0
	subq.w	#1, d0
	bpl.s	+
	moveq	#0, d0
+
	cmpi.w	#BS_ROWS-1, d0
	bls.s	+
	moveq	#BS_ROWS-1, d0
+
	rts

; d0 = the ID of the enemy on row d0 of the page shown, 0 if the row is empty.
BS_RowID:
	move.w	d1, -(sp)
	move.w	(BS_PAGE).w, d1
	mulu.w	#BS_ROWS, d1
	add.w	d1, d0
	move.w	d0, (BSP_NTH).l
	move.w	(BSP_NTH).l, d0
	move.w	(sp)+, d1
	rts

; a1 = an art: blank, with its top and bottom borders, its old runs forgotten.
BS_Blank:
	move.w	#BS_W*BS_H, d0
	jsr	(PM_ForgetRuns).l
	movea.l	a1, a0
	moveq	#BS_W-1, d0
-
	move.b	#$B9, (a0)+
	dbf	d0, -
	move.w	#BS_W*(BS_H-2)-1, d0
-
	move.b	#$26, (a0)+
	dbf	d0, -
	moveq	#BS_W-1, d0
-
	move.b	#$BE, (a0)+
	dbf	d0, -
	rts

; d0 = an ID, a1 = where in an art: its name, a run of ten cells.
BS_Name:
	lea	(EnemyNames).l, a0
	mulu.w	#EnemyNameLength, d0
	adda.w	d0, a0
	moveq	#EnemyNameLength, d4
	moveq	#WT_RUN_KIND_TEXT, d5
	jmp	(WT_Register).l

; a0 = a label (ended by $C4), a1 = where, d4 = cells.
BS_Label:
	moveq	#WT_RUN_KIND_LABEL, d5
	jmp	(WT_Register).l

BS_ListArt:
	lea	(BS_LIST_ART).w, a1
	bsr.w	BS_Blank
	lea	(BS_LIST_ART+BS_W).w, a1
	tst.w	(BSP_TOTAL).l
	bne.s	+
	lea	(BS_TextNone).l, a0
	addq.w	#2, a1
	moveq	#BS_W-2, d4
	bra.w	BS_Label
+
	moveq	#0, d6			; the row
-
	move.w	d6, d0
	bsr.w	BS_RowID
	tst.w	d0
	beq.s	+
	move.b	#$B4, (a1)		; the cursor's cells
	move.b	#$B5, 1(a1)
	movem.l	a0-a1, -(sp)
	addq.w	#2, a1
	bsr.w	BS_Name
	movem.l	(sp)+, a0-a1
	lea	BS_W*2(a1), a1
	addq.w	#1, d6
	cmpi.w	#BS_ROWS, d6
	bcs.s	-
+
	rts

; The details of the row under the cursor, then the input back to the list if
; this was a redraw of it.
BS_ViewWindow:
	tst.w	d1
	bne.w	BS_Done
	lea	(BS_VIEW_ART).w, a1
	bsr.w	BS_Blank
	move.w	(BS_ROW).w, d0
	bsr.w	BS_RowID
	move.w	d0, d7			; the ID
	beq.w	BS_ViewDone
	lea	(BS_VIEW_ART+BS_W*1+1).w, a1
	bsr.w	BS_Name
	move.w	d7, d0
	subq.w	#1, d0
	lsl.w	#6, d0
	lea	(EnemyData).l, a2
	adda.w	d0, a2			; its record
	move.b	42(a2), d0		; bit 5 biomonster, bit 6 robot
	lsr.b	#5, d0
	andi.w	#3, d0
	lsl.w	#2, d0
	lea	(BS_Types).l, a0
	movea.l	(a0,d0.w), a0
	lea	(BS_VIEW_ART+BS_W*3+1).w, a1
	moveq	#BS_W-2, d4
	bsr.w	BS_Label

	lea	(BS_Labels).l, a3
	lea	(BS_VIEW_ART+BS_W*5).w, a4
	moveq	#7-1, d6
-
	movea.l	(a3)+, a0
	movea.l	a4, a1
	moveq	#7, d4
	movem.l	a4, -(sp)
	bsr.w	BS_Label
	movem.l	(sp)+, a4
	lea	BS_W*2(a4), a4
	dbf	d6, -
	lea	(BS_TextPage).l, a0
	lea	(BS_VIEW_ART+BS_W*19).w, a1
	moveq	#5, d4
	bsr.w	BS_Label

	moveq	#0, d0
	move.w	44(a2), d0		; HP
	lea	(BS_VIEW_ART+BS_W*5+7).w, a1
	bsr.w	BS_Number
	move.w	38(a2), d0		; attack
	lea	(BS_VIEW_ART+BS_W*7+7).w, a1
	bsr.w	BS_Number
	move.w	40(a2), d0		; defense
	lea	(BS_VIEW_ART+BS_W*9+7).w, a1
	bsr.w	BS_Number
	moveq	#0, d0
	move.b	43(a2), d0		; agility
	lea	(BS_VIEW_ART+BS_W*11+7).w, a1
	bsr.s	BS_Number
	move.w	34(a2), d0		; EXP
	lea	(BS_VIEW_ART+BS_W*13+7).w, a1
	bsr.s	BS_Number
	move.w	36(a2), d0		; meseta
	lea	(BS_VIEW_ART+BS_W*15+7).w, a1
	bsr.s	BS_Number
	move.w	d7, (BSP_SELECT).l
	move.w	(BSP_SELECT).l, d0	; defeated
	lea	(BS_VIEW_ART+BS_W*17+7).w, a1
	bsr.s	BS_Number
	move.w	(BS_PAGE).w, d0		; page n of m
	addq.w	#1, d0
	lea	(BS_VIEW_ART+BS_W*19+5).w, a1
	jsr	(loc_11364).l
	move.w	(BSP_TOTAL).l, d0
	addi.w	#BS_ROWS-1, d0
	ext.l	d0
	divu.w	#BS_ROWS, d0
	lea	(BS_VIEW_ART+BS_W*19+10).w, a1
	jsr	(loc_11364).l
	lea	(BS_TextOf).l, a0
	lea	(BS_VIEW_ART+BS_W*19+8).w, a1
	moveq	#2, d4
	bsr.w	BS_Label
BS_ViewDone:
	move.w	(BS_FOCUS).w, d0
	beq.s	+
	move.w	d0, (window_index_saved).w	; a redraw: the input back to the list
	move.w	#2, (window_routine).w
+
	rts

; d0 = a number (a word), a1 = five cells: it, right-aligned.
BS_Number:
	movem.l	d1-d4/a2, -(sp)
	lea	(DecimalConverReferArray+$C).l, a2
	moveq	#4, d1
	jsr	(StartDecimalConversion).l
	movem.l	(sp)+, d1-d4/a2
	rts

BS_Labels:				; the rows from 5, two apart
	dc.l	BS_TextHP, BS_TextAttack, BS_TextDefense, BS_TextAgility
	dc.l	BS_TextEXP, BS_TextMeseta, BS_TextDefeated
BS_Types:
	dc.l	BS_TextOther, BS_TextBio, BS_TextRobot, BS_TextBoth

	charset	'A', "\11\12\13\14\15\16\17\18\19\20\21\22\23\24\25\26\27\28\29\30\31\32\33\34\35\36"
	charset	'a', "\37\38\39\40\41\42\43\44\45\46\47\48\49\50\51\52\53\54\55\56\57\58\59\60\61\62"
	charset	' ', 0
	charset	'-', $46
BS_TextHP:	dc.b	"HP", $C4
BS_TextAttack:	dc.b	"Attack", $C4
BS_TextDefense:	dc.b	"Defense", $C4
BS_TextAgility:	dc.b	"Agility", $C4
BS_TextEXP:	dc.b	"EXP", $C4
BS_TextMeseta:	dc.b	"Meseta", $C4
BS_TextDefeated: dc.b	"Defeated", $C4
BS_TextPage:	dc.b	"Page", $C4
BS_TextOf:	dc.b	"of", $C4
BS_TextOther:	dc.b	"Other", $C4
BS_TextBio:	dc.b	"Biomonster", $C4
BS_TextRobot:	dc.b	"Robot", $C4
BS_TextBoth:	dc.b	"Bio-robot", $C4
BS_TextNone:	dc.b	"None met yet", $C4
	charset
	even
	endif
