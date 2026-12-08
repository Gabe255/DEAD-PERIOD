class_name NPCTalk
## Dialogue generator for the made-up survivors (NPCGen). Each person gets a personality, an old job and
## someone they lost track of, and their lines are put together from those, so a nervous ex-cook and a
## joking ex-coach don't sound alike. At camp they cycle through things to say instead of repeating one
## line, and they react to what's going on: night, you being hurt, Bella, how many days it's been.
## {lost} = who they lost track of, {was} = their old job, {day} = days survived.

const MOODS := ["nervous", "tough", "funny", "grumpy", "sweet", "chatty"]

const JOBS := {
	"cook": {"was": "a cook at the diner", "work": ["fruit", 1, "cooked up"],
		"story": ["I was flipping eggs when the first one came through the back door. I hit it with the pan. It didn't care.",
			"The diner's freezer locked from the inside. Best and worst two days of my life."],
		"camp": ["If anybody finds spices out there - salt, pepper, anything - bring 'em. I'm begging you.",
			"Canned beans, five ways. Tonight's way is 'warm'.", "I'm keeping a list of what everybody won't eat. It's a short list now."],
		"chat": ["You ever had my hash browns? No? Then you haven't lived. ...Well. You know what I mean."]},
	"teacher": {"was": "a teacher over at the middle school", "work": ["bandage", 1, "rolled"],
		"story": ["I got my whole class onto the bus. Then I went back for the attendance sheet. Habit. Stupid habit.",
			"Thirty kids and I counted every single one out the door. I keep counting people now. I can't stop."],
		"camp": ["One of the little kids asked me for homework. HOMEWORK. I almost cried.", "I'm going to start lessons for the little ones. Reading, mostly. Maybe knots.",
			"You're Hollowbrook High, right? I won't tell anyone you're skipping."],
		"chat": ["Raise your hand if you've eaten today. ...Sorry. Twenty years of teaching."]},
	"bus driver": {"was": "a bus driver, route nine", "work": ["scrap", 2, "pulled"],
		"story": ["I drove route nine till the road was all wrecks. Kept the doors shut. Kept driving.",
			"Last stop I ever made, nobody got on. Nobody got off. I just sat there with the engine running."],
		"camp": ["Find me a bus that runs and I'll get this whole camp anywhere you want.", "I miss the hum of an engine. Weird thing to miss.",
			"Somebody leaves a door open at night again, I'm making 'em walk."],
		"chat": ["Exact change only. ...Old joke. Nobody laughs anymore."]},
	"mail carrier": {"was": "a mail carrier", "work": ["battery", 1, "dug up"],
		"story": ["I knew every house on my route. I knew every dog. Now I know which houses have them inside.",
			"Rain, snow, heat - nothing stopped the mail. This did."],
		"camp": ["I still know every street in this town. Ask me where anything is.", "I read people's mail now. Abandoned mail. It's... a lot.",
			"I found a letter at the Henderson place, never sent. I'm keeping it safe. Just in case."],
		"chat": ["You know what's in half these houses? Batteries. Junk drawers. Every single one."]},
	"coach": {"was": "a coach at the rec center", "work": ["ammo", 3, "packed"],
		"story": ["I was running drills when it started. Kids thought it was a fire drill. I let 'em think that.",
			"I've run a lot of laps in my life. Never ran like that."],
		"camp": ["Let's go, people! Morning laps! ...Nobody? Okay.", "You keep your stance low when you swing that thing. Trust me.",
			"Hydrate. I'm serious. Thirsty people make dumb choices."],
		"chat": ["Good hustle out there today. I mean that."]},
	"librarian": {"was": "the librarian downtown", "work": ["bandage", 1, "rolled"],
		"story": ["I hid in the archive room with a flashlight and a very long book. I finished it. Twice.",
			"The library was always quiet. It's quieter now."],
		"camp": ["I've been writing down everything that happens here. Somebody should remember it.", "Bring me any books you find. Even bad ones. Especially bad ones.",
			"Day {day}. I keep a journal too, you know. You're in it."],
		"chat": ["Shh. ...Sorry. Can't help it."]},
	"farmer": {"was": "a farmer out past Pinecrest", "work": ["fruit", 1, "grew"],
		"story": ["I lost the cows first. Then the fences. Then I just walked into town and hoped.",
			"My tractor's still out in the field with the keys in it. Nobody's taking it anywhere."],
		"camp": ["The dirt here's not bad. Give it a month and we'll have something green.", "Never thought I'd be guarding tomatoes with a crowbar.",
			"Storm's coming. You can smell it before you see it."],
		"chat": ["You plant it, you water it, you wait. Same with people, I figure."]},
	"plumber": {"was": "a plumber", "work": ["water", 1, "filtered"],
		"story": ["I was under a sink when the screaming started. Didn't come out for a while.",
			"I can fix any pipe in town. Couldn't fix this."],
		"camp": ["I rigged the rain barrel. Clean water, more or less. Mostly more.", "Do NOT drink from the creek without boiling it. I'm looking at everybody.",
			"Give me a wrench and an afternoon and I'll get you running water. Don't ask how."],
		"chat": ["Water first, food second, everything else third. That's the rule."]},
	"security guard": {"was": "a night guard at the mall", "work": ["ammo", 3, "packed"],
		"story": ["Twelve years of night shifts and nothing ever happened. Then everything happened.",
			"I locked the mall doors. Didn't help. They were already inside."],
		"camp": ["I'll take the night watch. I'm used to it. Can't sleep anyway.", "Your fence on the north side has a soft spot. I'd fix it.",
			"Flashlight, radio, coffee. That was my whole job. We're out of coffee."],
		"chat": ["Anything moves past the fence, I'll hear it. Don't worry."]},
	"barber": {"was": "a barber on Main Street", "work": ["bandage", 1, "stitched"],
		"story": ["Had a guy half-way through a fade when it started. Still think about that fade.",
			"My shop had a big front window. That was the problem."],
		"camp": ["Free haircuts. Seriously. Sit down. You look like a mop.", "I've got steady hands. I've been stitching cuts for Anna's kit.",
			"Everybody looks better with a clean line-up. Even at the end of the world."],
		"chat": ["You know who has the best stories? Barbers. And now I've got the worst ones."]},
	"delivery driver": {"was": "a delivery driver", "work": ["bottle", 1, "found"],
		"story": ["I had forty packages in the van. Left 'em all. Hope nobody was waiting on anything important.",
			"I knocked on a door to drop off a box. Something knocked back."],
		"camp": ["I know where every shortcut in this town goes. Some of 'em go to bad places now.", "Still got my scanner. It beeps. Makes me feel normal.",
			"Somebody ordered a trampoline to Oak Street right before it all went down. It's still on the porch."],
		"chat": ["Package for... nobody. Again."]},
	"retired": {"was": "retired - thirty years at the mill", "work": ["water", 1, "boiled"],
		"story": ["I've seen floods, fires and a tornado. Never this.", "My knees aren't what they were, but they got me here."],
		"camp": ["Back in my day we didn't have zombies. We had raccoons. Worse, honestly.", "You kids are doing alright. Better than alright.",
			"I'll keep the fire going. That's a job I can do sitting down."],
		"chat": ["Did I ever tell you about the flood of '89? ...No? Good. Long story."]},
}

const LOST := ["my dog, Pickles", "my little brother", "my mom", "my roommate", "my cat", "my best friend", "my grandpa", "my sister", "my neighbor's kid", "my husband", "my wife"]

const HELP := {
	"nervous": [["H-hello? Please? Is someone there?", "I can't - there's too many - please!"], ["Please don't leave! I'm in here!", "Oh no oh no oh no - HELP!"]],
	"tough": [["Over here! I can't hold 'em much longer!", "Clear 'em out and I'll come out swinging!"], ["Hey! I need a hand!", "Got a few on me - could use backup!"]],
	"funny": [["Hey! Hero person! Little help?", "I'd wave, but I'm busy NOT getting eaten!"], ["Customer service! Anyone?!", "This is not how I planned my week!"]],
	"grumpy": [["Are you deaf? OVER HERE!", "Took you long enough - HELP!"], ["Hey! You with the gun! Use it!", "Today, preferably!"]],
	"sweet": [["Please, if anyone's out there!", "I'm okay - I'm okay - but please hurry!"], ["Hello? Anybody? Please help!", "I won't make it alone!"]],
	"chatty": [["Hey! HEY! Over here! I've been yelling for an hour!", "There's like five of 'em - six - HELP!"], ["Is that a person?! A real person?! Over here!", "Please please please!"]],
}
const HELLO := {
	"nervous": ["You're... you're real. Okay. Okay. Thank you.", "I thought - I thought you were one of them. Sorry. Sorry."],
	"tough": ["Good shooting. I owe you.", "Took care of business. Respect."],
	"funny": ["My hero! I'd hug you but I smell like a dumpster.", "Ten out of ten rescue. Would get trapped again. ...No I wouldn't."],
	"grumpy": ["About time. ...Thanks. I mean it.", "Kids. Saving me. Great. ...Thank you."],
	"sweet": ["Oh, sweetheart. Thank you. Thank you so much.", "You came back for a stranger. That means something."],
	"chatty": ["Oh my gosh, a person! Do you know how long it's been since I talked to a person?", "Okay so I have SO many questions - first, thank you."],
}
const LOST_LINE := {
	"nervous": "I got split up from {lost}. I don't know where they went. I don't know anything.",
	"tough": "I lost track of {lost} on the way. If you see 'em... tell 'em I'm still kicking.",
	"funny": "I lost {lost} in all this. If you find 'em, tell 'em they still owe me five bucks.",
	"grumpy": "I lost {lost}. Don't say sorry. Just keep your eyes open.",
	"sweet": "I was looking for {lost} when they cornered me. Maybe they made it somewhere safe.",
	"chatty": "I was out looking for {lost} - have you seen anybody? Anybody at all?",
}
const GIFT := {
	"nervous": "Here - take this. Please. I don't even know how to use it.",
	"tough": "Take this. You'll put it to better use than me.",
	"funny": "Here's a tip for great service.",
	"grumpy": "Here. Don't make it weird.",
	"sweet": "Please, take this. It's the least I can do.",
	"chatty": "Oh! Here! Take this! I was saving it for - well, for this, I guess!",
}
const CAMP_MOOD := {
	"nervous": ["I check the fence three times a night. Is that normal? That's normal.", "Every time the wind blows I think it's them.", "It's quiet here. I like quiet. Quiet is good."],
	"tough": ["Anything comes over that fence, it's gonna regret it.", "Give me something to do. Sitting around makes me itchy.", "You're tougher than you look, kid."],
	"funny": ["Rate the camp? Food: two stars. Company: five. Zombies: zero, would not recommend.", "I've been practicing my scary face. For the zombies. Is it working?", "If I'd known the world was ending I'd have eaten way more pizza."],
	"grumpy": ["Somebody keeps stealing the good log by the fire. I know it's Ray.", "Don't talk to me before noon. ...It's past noon? Fine.", "Hmph. Not the worst camp I've been in. Only camp I've been in."],
	"sweet": ["Make sure Bella gets some of the good scraps, okay?", "Everybody's trying so hard. It makes me proud, honestly.", "You looked tired yesterday. Get some sleep tonight, promise?"],
	"chatty": ["Okay so Ray told me this story about a moose and I can't stop thinking about it.", "Did you know Mina can fix a radio with a paperclip? A PAPERCLIP.", "So who's dating who in camp? ...Nobody? Somebody's gotta be."],
}
const NIGHT := {
	"nervous": "It's dark. I hate the dark now. Stay close to the fire, okay?", "tough": "Night shift. My favorite. Nothing's getting past me.",
	"funny": "Night time. Scary story time. ...Wait, we're living in one.", "grumpy": "Go to bed. You'll be useless tomorrow.",
	"sweet": "Don't go out there at night, please. Wait for morning.", "chatty": "Can't sleep. Wanna hear about my old apartment? It had a balcony."}
const HURT := {
	"nervous": "You're bleeding - you're BLEEDING - somebody get Anna!", "tough": "You're hurt. Patch up before you go back out. That's an order.",
	"funny": "You look like I feel. Which is bad. Go see Anna.", "grumpy": "Sit down before you fall down. Idiot. ...Careful idiot.",
	"sweet": "Oh no, you're hurt. Sit, sit. Let me get you some water.", "chatty": "Whoa, what happened?! Was it a big one? Tell me after Anna fixes that."}
const BELLA := ["Bella! Who's a good girl? You are! Yes you are!", "That dog's smarter than half the people I used to work with.",
	"Bella sat with me all morning. Best part of my day.", "Bella stole my sock. I'm letting her keep it."]
const LATE := ["Day {day}. You know what? I think we're gonna make it.", "{day} days. I used to count days till the weekend.",
	"Still here. Day {day}. Still here."]


## A whole person's talk, made from the seed (same seed -> same person after a reload).
static func make(seed: int, name: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash("talk%d" % seed)
	var mood: String = MOODS[r.randi() % MOODS.size()]
	var jk: Array = JOBS.keys()
	var job: String = jk[r.randi() % jk.size()]
	var j: Dictionary = JOBS[job]
	var lost: String = LOST[r.randi() % LOST.size()]
	var hello: Array = HELLO[mood]
	var story: Array = j["story"]
	var helps: Array = HELP[mood]
	var lines := [
		"%s: %s" % [name, hello[r.randi() % hello.size()]],
		"%s: I was %s. %s" % [name, j["was"], story[r.randi() % story.size()]],
		"%s: %s" % [name, LOST_LINE[mood].replace("{lost}", lost)],
		"%s: %s" % [name, GIFT[mood]],
		"Elijah: Ray's camp, in the woods by the middle of town. You'll be safe there.",
	]
	if r.randf() < 0.5:
		lines.remove_at(2)   # not everybody wants to talk about it yet
	return {"mood": mood, "old_job": job, "lost": lost, "help": helps[r.randi() % helps.size()], "lines": lines,
		"job": j["work"], "talk_i": r.randi() % 5}


## What they say when you talk to them at camp: reacts to what's happening first, otherwise cycles.
static func camp(info: Dictionary, near_bella := false, player_hp := 100.0, night := false) -> Array:
	var nm: String = info["name"]
	var mood: String = info.get("mood", "sweet")
	var j: Dictionary = JOBS.get(info.get("old_job", "retired"), JOBS["retired"])
	var day: int = Game.cur_day() if Game.has_method("cur_day") else 1
	var fill := func(t: String) -> String:
		return t.replace("{lost}", info.get("lost", "my family")).replace("{was}", j["was"]).replace("{day}", str(day))
	if player_hp < 40.0:
		return ["%s: %s" % [nm, HURT[mood]]]
	if night and randf() < 0.5:
		return ["%s: %s" % [nm, NIGHT[mood]]]
	if near_bella and randf() < 0.3:
		return ["%s: %s" % [nm, BELLA[randi() % BELLA.size()]]]
	var pool: Array = []
	pool.append_array(j["camp"])
	pool.append_array(CAMP_MOOD[mood])
	pool.append("I keep thinking about {lost}. Do you think - no. Never mind." if mood in ["nervous", "sweet"] else "Any sign of {lost} out there? ...Didn't think so. Keep looking for me?")
	if day >= 3:
		pool.append(LATE[day % LATE.size()])
	var i: int = int(info.get("talk_i", 0))
	info["talk_i"] = i + 1
	var out := ["%s: %s" % [nm, fill.call(pool[i % pool.size()])]]
	if i % 4 == 3:   # now and then Elijah answers
		out.append(["Elijah: I hear you. For real.", "Elijah: Say less.", "Elijah: Ha. That's fair.", "Elijah: We good. We got this."][i / 4 % 4])
	return out


## A line for when they're chatting with someone else at camp (heard as banter in passing).
static func chat(info: Dictionary) -> String:
	var j: Dictionary = JOBS.get(info.get("old_job", "retired"), JOBS["retired"])
	var mood: String = info.get("mood", "sweet")
	var pool: Array = j["chat"] + CAMP_MOOD[mood]
	return pool[randi() % pool.size()]
