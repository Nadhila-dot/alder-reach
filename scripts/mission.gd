extends RefCounted
# Route through the nearest useful door, rather than marking an object in
# another version of the house. Everything is derived from the current save.
const Rooms=preload("res://scripts/mercy_rooms.gd")
const Floor=Rooms.Floor
const LAND="01     THE WRECK"
const HOUSE="02     FIND MARA"
const WARD="03     THE INFIRMARY"
const NAMES="04     RESTORE THE NAMES"
const RESCUE="05     BRING MARA BACK"
const RITE="06     THE REGISTER"

static func step(phase:String,task:String,tip:String,spot:=-1,point:=Vector2.INF)->Dictionary:
	return {"phase":phase,"task":task,"tip":tip,"spot":spot,"point":point}

static func missing(s)->Array[String]:
	var needs:Array[String]=[]
	if not s.nell:needs.append("Nurse   /   Use the nurse’s camera in the West Wing." if s.camera_found else "Nurse   /   Find the camera in the real kitchen first.")
	if not s.kit:needs.append("Boy   /   Use the ferry token in the West Wing." if s.ledger else "Boy   /   Read the passenger roll at the island chapel first.")
	if not s.confession:needs.append("Mara   /   Listen at the bed marked M. VENN in the real infirmary.")
	return needs

static func current(s)->Dictionary:
	if s.ending:
		return step("STORY COMPLETE",s.ENDINGS[s.ending],"Explore freely. Start a new slot to choose another ending.")
	if s.departing:
		return step(RITE,"E   Leave through the front door","Carry the register out of the kitchen with Mara.",0)
	if s.carrying:
		if s.zone==Floor.WEST:
			return step(RESCUE,"E   Go through the Infirmary door","Stay in the Unkept. X leaves Mara behind.",0)
		return step(RESCUE,"E   Reach the cot marked TRAVELER","Follow the red thread to your body. X leaves Mara behind.",3)
	if s.vigils.active:return s.vigils.goal()
	if not s.indoor:
		var coast=s.island
		if not coast.wrecked and not s.ledger and not s.tape and s.life.actor().distance_to(coast.SHORE)<39.:
			return step(LAND,"E   Search the red case by the wreck","Walk up to the red case for food, wood and dreamglass.",-1,coast.SHORE)
		if not s.ledger:
			return step(HOUSE,"E   Read the chapel ledger","Look for the gold diamond west of the lake. F gets you in and out of the truck.",-1,coast.chapel)
		return step(HOUSE,"E   Enter Mercy House","Find the front door on the west shore of the lake.",-1,coast.house)
	if s.zone==Floor.KITCHEN:
		if not s.tape:return step(HOUSE,"E   Play the cassette on the table","Approach the dining table to hear the message Mara left you.",4)
		if not s.camera_found:return step(HOUSE,"E   Inspect the mourning camera","Look on the dresser marked MOURNING CAMERA. It can identify the nurse.",2)
		if not s.transcript:return step(HOUSE,"E   Read the signed transcript","Check the papers opposite the camera against Mara’s tape.",3)
		if not s.ledger:return step(HOUSE,"E   Leave for the island chapel","Use the front door, then M for the map. Read the chapel ledger before returning.",0)
		if s.full_rite:
			if s.mark:return step(RITE,"E   Choose at the kitchen table","Review the three responses. You must confirm before anything is final.",4)
			return step(RITE,"E   Read the register on the table","You can take the keeper’s mark without committing to an ending.",4)
		return step(WARD,"E   Use the Upstairs door","The infirmary is upstairs. Find Mara’s bed before using the empty cot.",1)
	if s.zone==Floor.WARD:
		if not s.confession:return step(WARD,"E   Listen at the M. VENN bed","Play the recording beside Mara before using the traveler’s cot.",2)
		if s.rescued:return step(RITE,"E   Go down to the kitchen","Mara is awake. Return to the kitchen and check the register.",0)
		if not s.camera_found or not s.ledger:
			return step(HOUSE,"E   Go down to the kitchen","Find the camera in the kitchen." if not s.camera_found else "Leave by the front door and visit the island chapel.",0)
		if not s.prepared:return step(WARD,"E   Prepare the TRAVELER cot","This makes the infirmary a shelter. Use the same cot again to cross.",3)
		return step(WARD,"E   Use the TRAVELER cot again","Your spirit will leave your body. C lets you craft an optional protective ward.",3)
	# Never direct the player to a locked clue or a tape that can only repeat.
	if s.rescued:return step(RITE,"X   Return to the real infirmary","Mara is already awake. Return to the kitchen register.")
	if s.hold>0.:return step(NAMES,"Wait for Mara to finish signing","The name is safe once the second signature appears.")
	if not s.camera_found and not s.nell:
		return step(NAMES,"X   Wake up for the kitchen camera","Go downstairs and inspect the mourning camera. Restored names stay safe.")
	if not s.ledger and not s.kit:
		return step(NAMES,"X   Wake up for the chapel ledger","Leave Mercy House and read the ledger at the chapel. Restored names stay safe.")
	if not s.confession:
		return step(WARD,"X   Wake up for Mara’s confession","In the real infirmary, press E at the M. VENN bed. Restored names stay safe.")
	if s.zone==Floor.UNKEPT:
		return step(NAMES,"E   Go through the West Wing door","This is the Unkept, a spirit copy of the house. The burned door opens here.",1)
	if not s.nell:
		return step(NAMES,"E   Inspect the nurse’s camera","At the dresser marked NURSE, match the name to the camera in your notes.",2)
	if not s.kit:
		return step(NAMES,"E   Inspect the ferry token","At the dresser marked FERRY, match the brass swallow to the chapel record.",3)
	if s.record:
		return step(RESCUE,"E   Take Mara’s hand at the table","You have both names and her confession. Return to the West Wing table.",4)
	return step(RESCUE,"E   Play the recording on the table","Both names are safe. Use the West Wing dinner table to reach Mara.",4)
