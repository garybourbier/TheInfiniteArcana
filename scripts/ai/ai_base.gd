class_name AIBase
extends RefCounted

## Interface d'un agent de tournoi (mission 0018).
##
## Ce moteur expose l'IA comme un index de carte choisi dans une main
## (scripts/core/tarot_rules.gd) : un agent reçoit donc l'état de la donne et la
## liste des index légaux, et rend un index. Les agents livrés sont des
## enveloppes autour des règles du jeu réel — il n'existe pas de simulateur
## complet permettant un Minimax ou un MCTS sur l'information cachée.

const DEFAULT_NAME := "Base"
const DEFAULT_VERSION := "1.0"

## Identifiant lisible posé par le registre (AIRegistry.register) : c'est lui
## que le tournoi utilise dans les classements et les exports quand il existe.
var label := ""

## Identifiant de la stratégie (sert de clé de reconstruction après une
## sauvegarde et de radical d'identifiant dans un tournoi).
func get_id() -> String:
	return "base"

func get_name() -> String:
	return DEFAULT_NAME

func get_version() -> String:
	return DEFAULT_VERSION

## Paramètres nécessaires pour reconstruire l'agent à l'identique.
func get_params() -> Dictionary:
	return {}

## Index de carte à jouer, ou -1 si aucun coup n'est possible.
## `game_state` est en lecture seule : main (`hand`), pli en cours (`trick`),
## talon, compteurs et historique pour les stratégies qui les exploitent.
func choose_move(game_state: Dictionary, legal_moves: Array) -> int:
	if legal_moves.is_empty():
		return -1
	return int(legal_moves[0])
