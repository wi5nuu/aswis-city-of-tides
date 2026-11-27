extends RefCounted
const DISPATCH := Vector3(8,0,8)
const STORE := Vector3(60,0,8)
const FUEL := Vector3(-60,0,8)
const PIER := Vector3(8,0,-60)
const CLINIC := Vector3(8,0,60)
const JOBS := [
	{"title":"First light","brief":"Collect the manifest at East Market","reward":95,"stops":[STORE,PIER],
	"text":["Collect the manifest at East Market","Deliver the manifest to Pier House"]},
	{"title":"Cold chain","brief":"Bring your coupe. The clinic needs a refrigerated parcel.","reward":180,"stops":[FUEL,CLINIC],
	"text":["Drive to West Service for the cold box","Drive the cold box to the clinic before it warms"]},
	{"title":"After the tide","brief":"Survey the tide gauge and carry the reading back to dispatch.","reward":140,"stops":[PIER,CLINIC,DISPATCH],
	"text":["Survey the tide gauge at Pier House on foot","Get the clinic observer’s signature on foot","Return the signed flood report to dispatch"]}
]
var job := 0
var step := -1
var timer := 0.0
func finished() -> bool:
	return job >= JOBS.size()
func title() -> String:
	return "Harbor hours" if finished() else str(JOBS[job].title)
func objective() -> String:
	if finished(): return "Free roam · Explore Tideglass Harbor"
	if step < 0: return "Meet dispatch for a new assignment"
	return str(JOBS[job].text[step]) + ("  ·  %ds" % ceili(timer) if timer > 0 else "")
func target() -> Vector3:
	return DISPATCH if step < 0 or finished() else JOBS[job].stops[step]
func reset() -> void:
	job = 0
	step = -1
	timer = 0
func restore(data: Dictionary) -> void:
	job = clampi(data.get("job",0),0,JOBS.size())
	step = -1 if finished() else clampi(data.get("step",-1),-1,JOBS[job].stops.size()-1)
	timer = clampf(data.get("timer",0),0,100)
func advance(driving: bool) -> Dictionary:
	if finished(): return {"note":"Dispatch is clear. The harbor is yours."}
	if step < 0:
		step = 0
		return {"note":JOBS[job].brief}
	if job == 1 and not driving: return {"note":"Bring the coupe to carry the cold box."}
	if job == 2 and driving: return {"note":"Step out to speak with the observer."}
	step += 1
	if step >= JOBS[job].stops.size():
		var reward := int(JOBS[job].reward)
		var name := title()
		job += 1
		step = -1
		timer = 0
		return {"note":"%s complete  ·  +$%d" % [name,reward],"reward":reward}
	if job == 1: timer = 100
	return {"note":objective()}
