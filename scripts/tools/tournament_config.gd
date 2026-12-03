class_name TournamentConfig
extends Resource

## Réglages d'un tournoi (mission 0018).
##
## seed_policy :
##   - "fixed_per_match"  : graine = base + numéro de match (défaut, reproductible) ;
##   - "fixed_tournament" : même graine pour tous les matchs ;
##   - "random"           : graine tirée au sort à chaque match.
## time_limit_ms = 0 désactive la limite par match.

@export var mode: String = "B"
@export var seed_policy: String = "fixed_per_match"
@export var matches_per_pairing: int = 2
@export var time_limit_ms: int = 5000
@export var allow_draws: bool = true
@export var scoring: Dictionary = {"win": 3, "draw": 1, "loss": 0}
@export var tiebreakers: Array = ["head_to_head", "score_diff", "total_score"]
