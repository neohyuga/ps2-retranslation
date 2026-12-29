	if scooter_music

; ObjJetSctr_Init, riding the Jet Scooter: its sound uses the one-byte queue the
; map's music was just put in. If that is still waiting, stay in Init and try again
; next frame: the music starts first, as it must (PlayMusic clears every track).
Fix_ScooterSound:
	tst.b	(sound_queue).w
	beq.s	+
	move.w	#0, $22(a0)
	rts
+
	move.b	#$D8, (sound_queue).w
	rts

	endif
