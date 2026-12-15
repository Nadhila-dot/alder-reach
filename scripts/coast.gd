extends RefCounted
# Cut the coast after scattering, so the existing forest and clearings inland
# keep their seeds. The eastern headland runs right up to the road boundary.
const Land=preload("res://scripts/land.gd")
const BEACH=Vector2(-19,194)

static func offshore(p:Vector2)->bool:
	return maxf(absf(p.x),absf(p.y))>175. or (p.y>145. and absf(p.x-BEACH.x)<15.)

static func shape(land:Land,groups:Dictionary):
	for iz in Land.N:
		var z:=land._axis(iz)
		for ix in Land.N:
			var x:=land._axis(ix)
			var p:=Vector2(x,z)
			if not offshore(p):continue
			var i:=iz*Land.N+ix
			var edge:=maxf(absf(x),absf(z))
			var cove:=absf(x-BEACH.x)
			var shore:=199.+5.*sin(.084*x+.024*z)+4.*cos(.12*z+.041*x)
			shore-=smoothstep(140.,200.,minf(absf(x),absf(z)))*19.
			shore=lerpf(shore,220.,smoothstep(167.,201.,x)*(1.-smoothstep(150.,180.,absf(z))))
			# Keep the steep northern bluff above the narrows.
			var bluff:=(1.-smoothstep(5.,25.,absf(x)))*smoothstep(164.,175.,-z)
			shore=lerpf(shore,211.,bluff)
			var shelf:=clampf((shore-edge)*.21,-12.,6.)
			var h:=lerpf(land.heights[i],shelf,smoothstep(175.+17.*bluff,maxf(182.,shore-4.),edge))
			# A continuous walking path from the boat to the road.
			var path:=(1.-smoothstep(5.,15.,cove))*smoothstep(145.,153.,z)
			var ramp:=maxf(0.,(198.-z)*.214)
			land.heights[i]=lerpf(h,clampf((198.-z)*.12,-10.,0.)+ramp,path)
			land.canopy[i]*=(1.-maxf(path,smoothstep(175.,185.,edge)))
	for kind in groups:
		for tile in groups[kind].keys():
			var items:Array=groups[kind][tile]
			var kept:=[]
			for j in range(0,items.size(),2):
				var pose:Transform3D=items[j]
				if offshore(Vector2(pose.origin.x,pose.origin.z)):continue
				kept.append(pose)
				kept.append(items[j+1])
			if kept.is_empty():groups[kind].erase(tile)
			else:groups[kind][tile]=kept
	for bucket:Array in land.cells.values():
		for j in range(bucket.size()-1,-1,-1):
			var o:Vector4=bucket[j]
			if offshore(Vector2(o.x,o.y)):bucket.remove_at(j)
