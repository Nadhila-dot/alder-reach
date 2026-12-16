extends RefCounted
# The coast cuts away existing vegetation. Leave a winding path to the truck.
static func plant(forest):
	var rng:=RandomNumberGenerator.new()
	rng.seed=2571
	for side in [-1,1]:
		for i in 33:
			var z:=rng.randf_range(151.,197.)
			var x:float=-19.+side*rng.randf_range(2.6,8.)+sin(z*.43)*.75
			var center:=Vector2(x,z)
			var height:float=forest.land.height(center)
			if height<.18:continue
			if i%3==1:forest.place("rock_moss_set_012",center,Vector3(1.2,.75,1.1)*rng.randf_range(.4,1.4),rng.randf()*TAU,-.19)
			for j in 9:
				var p:=center+Vector2.from_angle(j*2.4)*sqrt(j)*.46
				if absf(p.x+19.)<1.28 or forest.land.steep(p,.8):continue
				var kind:String=["Ladyfern","Crozier","Mahonia"][j%3] if height>4. else ["Blueflag","Reedmace","Ladyfern"][j%3]
				forest.place(kind,p,Vector3.ONE*rng.randf_range(.4,1.08),rng.randf()*TAU,-.032)
	for bank:Vector2 in [Vector2(-21.9,188.4),Vector2(-16.3,186.2),Vector2(-24,181),Vector2(-15,174)]:
		forest.place("dead_tree_trunk0",bank,Vector3.ONE*.85,.97,-.09)
		for j in 16:
			var p:=bank+Vector2.from_angle(j*2.4)*sqrt(j)*.34
			forest.place("Blueflag" if j%3 else "Ladyfern",p,Vector3.ONE*rng.randf_range(.44,.8),rng.randf()*TAU,-.04)
