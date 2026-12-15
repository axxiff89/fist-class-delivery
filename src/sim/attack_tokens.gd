class_name AttackTokens
extends RefCounted
## Begrenzt, wie viele Gegner gleichzeitig angreifen dürfen.
##
## Ein Gegner braucht ein Token, um auf einen Spieler loszugehen. Wer keins
## bekommt, kreist und wartet. Die Zahl steigt mit der Spielerzahl.

var max_tokens: int = 2
var holders: Array[int] = []


func set_player_count(players: int) -> void:
	max_tokens = 1 + maxi(players, 1)


func try_acquire(id: int) -> bool:
	if holders.has(id):
		return true
	if holders.size() >= max_tokens:
		return false
	holders.append(id)
	return true


func release(id: int) -> void:
	holders.erase(id)


func holds(id: int) -> bool:
	return holders.has(id)
