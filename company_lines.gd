extends RefCounted
# Everything Issa, Bodd and Seven say to you and about you at home. company.gd decides when.
# Issa's talks: one an evening, beside her, from the day Bodd has a bed.
const TALKS=[
 ["I’d been calling for a while when you answered. The last few weren’t polite.",
  "You said you’d come on foot, and I thought, well, that one’s going to die.",
  "Then you picked me up like a toolbox and walked. I’ve been revising my opinion of humans ever since.",
  "I’m not done yet. You might have to stay a while."],
 ["On a Veln ship you’re never more than a few steps from a chair. We tire. It’s not a tragedy, it’s furniture.",
  "You don’t sit down. You come in half dead, build a wall and go out again. I should find that annoying.",
  "I used to watch gauges for a living. Now I watch that door. The pay’s worse.",
  "You always come back through it, though. Keep doing that and I’ll keep the heat on."],
 ["I keep saying I’m filing a correction with the survey. There’s nobody to file it with. I found that out a while ago.",
  "I still write it. What you built. What you carried home. What you said that made Bodd drop a pan.",
  "I just like having a reason to write about you.",
  "That was the professional version. Ask me for the other one some night."]]
# E on Issa, in turn
const ISSA=[
 "You again. Good. I was running out of things to pretend to fix.",
 "Stand there a moment. You’re blocking the draught and I like the view.",
 "I checked your suit’s seals while you slept. All of them, twice. It’s called being thorough.",
 "If you’re going out, go. If you’re staying, sit down. Don’t hover, it’s distracting.",
 "You smell of woodsmoke and poor decisions. It’s not the worst combination."]
# These join in once you have had all three talks
const ISSA_LATER=[
 "I finished today’s report. You’re in it. You’re in all of them.",
 "Come back in one piece. That’s not a request, it’s maintenance.",
 "I had something clever to say. Then you walked in."]
# At the bench or a forge
const ISSA_WORK=[
 "Mind the forge. It’s hot. So are you, but the forge will leave a mark.",
 "Stand there. No, there. You’re blocking the wrong light.",
 "I’m making this better. You can watch. You don’t have to be quiet about it."]
# The first time you talk to her after the third
const OTHER="The other report? Not yet. I’m still enjoying the research."
# E on Bodd: sleeping close to Issa, or with a house of his own
const BODD=[
 "The stove’s good. The company’s loud. That’s not the stove’s fault.",
 "She asked me what you like. I said soup. She said that wasn’t what she meant.",
 "These walls are thin, human. I’ve checked. I was hoping I was wrong.",
 "If you’re building this week: one house, one door, one bed. Put it where I can’t see this one.",
 "Supper’s on when it’s on. Eat it here. Not over there, where you two stare at each other."]
const BODD_APART=[
 "Supper’s when it’s ready. Knock first. I like that I can say that now.",
 "I shut my door this morning and nothing happened. It was beautiful.",
 "I can still hear her laughing from here. It’s not so bad, from here."]
# At the stove
const BODD_COOK=[
 "Don’t touch the pan. Don’t advise the pan.",
 "Taste this. No, too late. It’s mine now.",
 "This is the quietest spot in the house. Then you came over, and she’ll be next."]
# Issa, the first time she sees you in it
const WEAR={
 "hide_vest":"You made clothes out of something that ran at you. That’s the most human thing I’ve ever seen. Turn round.",
 "scout_vest":"No sleeves. At last, somebody with taste. I’m not staring, I’m taking measurements.",
 "amber_plate":"That’s a lot of armor for someone who only wanted to say hello. Turn round. Slowly.",
 "dune_vest":"The coat suits you. That’s my professional opinion. I have others.",
 "tile_plate":"You’re wearing a roof. I build roofs. I have never felt so understood."}
const HURT="You’re bleeding on my floor. Sit down. I’m cross, and it’s not about the floor."
const MISSED="There you are. I’d started talking to Bodd. We ran out of soup to discuss."
const OWN_HOUSE="My own house. My own door. I shut it just to hear nothing. Thank you, human."
# What you overhear. Each is heard once before any comes round again, first in the list first.
# when: close / apart = how near Bodd sleeps to Issa, seven = she lives here, arrows = Issa is making them, kiln = Seven has one,
# working = Issa is at a bench or forge, cooking = Bodd is at the stove, sunning = Seven is lying in the sun
const OVERHEARD=[
 {"id":"hello","when":[],"say":[["ISSA","You must be Bodd. I’m Issa. I was here first."],["BODD","I was told there’d be a kitchen."],["ISSA","There’s a human. It’s nearly as warm."],["BODD","I’m going to go and find the kitchen."]]},
 {"id":"always","when":["seven"],"say":[["SEVEN","Is it always like this?"],["BODD","It used to be only her. I had hope."],["ISSA","You had soup."]]},
 {"id":"late","when":["seven","missed"],"say":[["SEVEN","You’re late."],["ISSA","We’re not worried."],["SEVEN","We just happened to be standing at the door."]]},
 {"id":"resin","when":[],"say":[["ISSA","You’ve got resin in your hair. Come here, I’ll get it out."],["BODD","I’m right here."],["ISSA","Then hold the lamp."]]},
 {"id":"bench","when":["working"],"say":[["ISSA","Hold this a moment. No, that’s my hand."],["BODD","I’m right here."],["ISSA","You’re always right here."]]},
 {"id":"sun","when":["seven","sunning"],"say":[["ISSA","Some of us are working."],["SEVEN","Some of us run on sunlight."],["ISSA","You do not."],["SEVEN","You’ve never asked."]]},
 {"id":"side","when":["seven"],"say":[["ISSA","Seven’s got your side of the fire again."],["SEVEN","It’s the warm side."],["ISSA","It’s a fire. It’s round."]]},
 {"id":"house","when":["close"],"say":[["BODD","When you build again, human, a thought. A separate house. For me. Over there."],["ISSA","How far over there?"],["BODD","What’s on the other side of the valley?"]]},
 {"id":"window","when":["seven","kiln"],"say":[["SEVEN","I made him a window."],["ISSA","I fixed his suit. He’d be dead."],["SEVEN","He’d be dead with no view."]]},
 {"id":"supper","when":[],"say":[["BODD","I made supper. You two were looking at each other. I ate it."],["ISSA","All of it?"],["BODD","You had time to object."]]},
 {"id":"browning","when":["cooking"],"say":[["ISSA","Is that burning?"],["BODD","It’s browning."],["ISSA","It’s on fire, Bodd."],["BODD","Briefly."]]},
 {"id":"yard","when":["seven","sunning"],"say":[["BODD","Seven’s lying in the yard again."],["ISSA","I noticed. So did the human."],["BODD","The human walked into a wall."]]},
 {"id":"desert","when":["seven"],"say":[["ISSA","He crossed a desert for you."],["SEVEN","He carried you home."],["ISSA","He did. I’d like that remembered."]]},
 {"id":"wall","when":["close"],"say":[["ISSA","Did you sleep well?"],["BODD","No. The wall is thin and you talk about him."],["ISSA","I was asking the human."]]},
 {"id":"arrows","when":["seven","arrows"],"say":[["ISSA","Your arrows are done. I made extra. No reason."],["SEVEN","There’s a reason."],["ISSA","Go and watch your kiln."]]},
 {"id":"cold","when":[],"say":[["ISSA","Stay by the heater. You’re cold."],["BODD","I’m also cold."],["ISSA","You’re insulated."]]},
 {"id":"soup","when":["seven","close"],"say":[["BODD","I made soup. I’m leaving it here and going."],["SEVEN","You live here, Bodd."],["BODD","I noticed. I’ve asked about that."]]},
 {"id":"stir","when":[],"say":[["ISSA","That suit needs adjusting. Come here and take it off."],["BODD","I’m going to go and stir something."],["ISSA","There’s nothing on the stove."],["BODD","I’ll stir it anyway."]]},
 {"id":"heater","when":["seven"],"say":[["SEVEN","He looked at you when he came in."],["ISSA","He looked at the heater."],["SEVEN","You were in front of the heater."],["ISSA","Was I."]]},
 {"id":"dark","when":[],"say":[["ISSA","I told Bodd you’d be back before dark."],["BODD","I didn’t ask."],["ISSA","I told him anyway."]]},
 {"id":"sides","when":["seven"],"say":[["MARA","I have been asked to take sides. I declined. One of them has access to my wiring."],["ISSA","Smart ship."]]},
 {"id":"far","when":["apart"],"say":[["BODD","I can still hear you!"],["ISSA","You’re in another house, Bodd."],["BODD","It isn’t far enough!"]]},
 {"id":"soot","when":[],"say":[["ISSA","You’ve got soot on your face. Leave it. It suits you."]]},
 {"id":"view","when":[],"say":[["ISSA","Don’t mind me. I’m only checking the view hasn’t changed."]]}]
