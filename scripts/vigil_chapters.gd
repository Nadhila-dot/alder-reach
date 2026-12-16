extends RefCounted
# A stop is a map anchor, an interaction and an observation. The last stop
# of each chapter opens once the island is dark. Clues remain in the archive.
const CHAPTERS=[
	["The spare wrist",[
		["Trailhead","fuel","Bank at least one log at Trailhead. Someone tied red thread around the cold ashes."],
		["Grove","plate1","Through the lens you count ten faces on nine posts."],
		["Chapel","music","The chapel bell answers a much smaller bell beneath the floor."]],
		"Nell tied a bell to every child before the evacuation. The last one rang on an empty wrist.",[1,3,2]],
	["The patient in the rain",[
		["Supply02","inspect","A chart reads M. Venn. Under next of kin, someone has written HOUSE."],
		["HighPines","pantry","Nell kept a ration for the night nurse. Put one in the pantry."],
		["Grove","stare","Keep the visitor in sight. The longer you watch, the older its coat gets."]],
		"At the fire, a woman held out both hands. She had been carrying the rain like a bowl."],
	["Return passage",[
		["Ridge","inspect","The ferry master’s boots are full of ticket stubs. Every last one is punched twice."],
		["Gate","plate2","The second punch is the shape of a tiny swallow."],
		["Crossing","test","Which mark let the dead board a second time?"]],
		"The swallow on Kit’s token is a return fare. His mother booked it the morning after he died.",
		["A brass key","A swallow","A clock face"],2],
	["The drowned hour",[
		["Belfry","plate3","The loose bell is tied inside Mara’s pocket."],
		["EastBank","fuel","At East Bank the wood is wet on the inside. Stack a log."],
		["Shore","inspect","The hull bears the same number as the frozen clock."],
		["House","music","Play the tune that stopped the clocks."]],
		"The ferry sank at 02.16. A photograph of supper taken at 02.15 shows every guest already wet.",[2,1,3,1]],
	["A hand on the line",[
		["HighPines","thread","Collect the end of Nell’s cord. Carry it on foot to the grove."],
		["Grove","deliver","Someone pulls lightly from the far side of the trees."],
		["Chapel","back","Turn your back on the apparition. Do not answer when it moves."]],
		"The other end comes back with a hospital tag. It bears your name, in your adult handwriting."],
	["The second hunger",[
		["Hart","hunt","Follow the luminous prints with the Echo Bow. Bring provisions for the uncounted."],
		["SouthBay","pantry","Leave a ration where the children waited for the rescue boat."],
		["Shore","stare","Watch the passenger who never got off the boat."]],
		"You find your own lunch tin in the sand. Inside is a tooth you lost three years after the fire."],
	["Arithmetic for orphans",[
		["Supply11","inspect","The first page lists eight pupils. There are nine dents in the photograph."],
		["EastBank","inspect","Robin’s initials are carved through the varnish. The wood underneath is dry."],
		["Gate","reverse","The gate answers a question before you ask. Play its reply backwards."]],
		"Mara made up an extra pupil for attendance. If the house called Robin, nobody living had to answer.",[3,1,2]],
	["The photograph breathes",[
		["Crossing","inspect","An envelope of salt-stiff photographs. Only the windows are in focus."],
		["Ridge","fuel","Bank a log to dry out the witness book."],
		["Belfry","test","Who invented Robin’s name to protect the children?"]],
		"Robin was a hiding place. Something learned to stand inside it. Now it remembers being loved.",
		["Nell Vale","The ferryman","Mara Venn"],3],
	["Two mothers",[
		["Gate","thread","Carry the ferry cord across the river on foot. Don’t let it catch in the wheels."],
		["Belfry","deliver","The bell has two clappers. One is wrapped in a child’s mitten."],
		["House","music","The last four knocks carry a fifth, much softer note."]],
		"One Mara counted the children out. The other counted them in. They spoke from the same mouth.",[1,2,2,3,1]],
	["The keeper’s wage",[
		["Trailhead","pantry","Set aside a meal for the person who stayed behind."],
		["Supply04","inspect","Thirteen pay envelopes. Each holds one inch of a birth certificate."],
		["HighPines","back","The figure will wear a familiar face. Do not turn round."]],
		"Mara paid for every safe night with a memory. The last envelope contains the day Kit learned to swim."],
	["What the tide took",[
		["SouthBay","fuel","Light the signal at South Bay."],
		["Shore","thread","Carry the line from the boat on foot. The marks are the heights of children."],
		["Trailhead","deliver","The last mark is higher than the door."],
		["Grove","reverse","When you were little, Nell taught you to sing the last line first."]],
		"Your own voice is under the tape. You were teaching Mara how to find you if you ever forgot her.",[2,3,1,1]],
	["Someone at home",[
		["EastBank","inspect","A door key in a nesting box. It fits your apartment back on the mainland."],
		["Crossing","inspect","On the back of the key, a message. ASK WHO THEY ARE. The ink is still wet."],
		["Chapel","test","Which sentence really belongs to Mara?"]],
		"The tape arrived twenty-five years late. The address, unlike the voice, was written yesterday.",
		["Ask who they are.","If they sound frightened, let them in.","Write Robin in."],1],
	["The thirteenth chair",[
		["Belfry","inspect","You take down the bell from Mara’s pocket. For once the whole island is quiet."],
		["Ridge","pantry","Set out the last supper. When you close the pantry, somebody says thank you."],
		["Grove","inspect","In the empty oval, your reflection waves goodbye before you do."],
		["House","reverse","Undo the welcome. Ring the last bell first."]],
		"The bell has no clapper. It has been ringing in your hand all this time. The register unlocks.",[3,2,1,3,1]]
]
