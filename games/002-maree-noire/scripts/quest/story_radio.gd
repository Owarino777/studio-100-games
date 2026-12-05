class_name StoryRadio
extends RefCounted
## The Brest radio (docs/STORY.md): the brigade calls "Kerlann Un" at
## certain rounds. The only living voices of the night: time passes, help
## is promised, then only the bell answers. Typed out over the radio's
## static a few seconds into the round (after the intro on round 1).

const DELAY := 4.0
const DELAY_FIRST := 11.0
const MESSAGES := {
	1: "RADIO — Brest à Kerlann Un. La station ne répond plus depuis le 12. Constatez et rendez compte. Terminé.",
	2: "RADIO — Brest à Kerlann Un. La vedette ne peut pas sortir : coefficient 112, mer forte. Tenez jusqu'à l'aube.",
	4: "RADIO — Brest à Kerlann Un. Le sémaphore signale des silhouettes sur l'estran. Restez à l'abri du fort.",
	6: "RADIO — Brest. L'évêché a retrouvé une copie du registre de l'abbé Guivarc'h. Il parle d'un rite pour ceux que la mer garde : des croix de cire.",
	8: "RADIO — Brest. Télex du Dr Kerhervé, le 13 au soir : « Ne laissez pas le phare s'éteindre. » Nous ne comprenons pas.",
	10: "RADIO — Brest. Le sémaphore voit un homme en scaphandre marcher sur la digue. Kerlann Un, confirmez.",
	13: "RADIO — Brest. La tempête faiblit. La vedette sortira à la marée du matin. Tenez bon.",
	16: "RADIO — Kerlann Un, si vous nous recevez… nous ne recevons plus que la cloche.",
	20: "RADIO — … (seule la cloche répond)",
}


static func message(round_number: int) -> String:
	return str(MESSAGES.get(round_number, ""))


static func delay(round_number: int) -> float:
	return DELAY_FIRST if round_number == 1 else DELAY
