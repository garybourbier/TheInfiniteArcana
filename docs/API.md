# API GDScript — Infinite Arcana

Documentation des classes publiques du moteur de tarot à deux joueurs.
Les valeurs de points sont stockées en **demi-points** (les cartes de l'As au 10
valent `1`, le Roi vaut `9`) ; `TarotDeck.points_text()` convertit en points
affichables.

Tous les chemins ci-dessous sont relatifs à `res://`.

- [`TarotDeck`](#tarotdeck) — `scripts/core/tarot_deck.gd`
- [`TarotRules`](#tarotrules) — `scripts/core/tarot_rules.gd`
- [`TarotGame`](#tarotgame) — `scripts/core/tarot_game.gd`
- [`TarotBenchmarkRunner`](#tarotbenchmarkrunner) — `scripts/core/benchmark_runner.gd`
- [Correspondance avec les noms de la fiche de mission](#correspondance-avec-les-noms-de-la-fiche-de-mission)

---

## `TarotDeck`

`class_name TarotDeck extends RefCounted`

Construction du paquet français de 78 cartes.

### Constantes

| Nom | Type | Contenu |
| --- | --- | --- |
| `SUITS` | `Array[String]` | `["spades", "hearts", "diamonds", "clubs"]` |
| `SUIT_SYMBOLS` | `Dictionary` | Symbole Unicode par couleur (`♠ ♥ ♦ ♣`) |
| `RANK_NAMES` | `Dictionary` | Nom français des figures (1, 11, 12, 13, 14) |

### `static func create_deck() -> Array[Dictionary]`

Retourne le paquet complet de **78 cartes** : 4 couleurs × 14 rangs, 21 atouts
et l'Excuse. Le paquet vaut 91 points (182 demi-points).

Chaque carte est un `Dictionary` :

| Clé | Type | Description |
| --- | --- | --- |
| `id` | `String` | Identifiant stable : `spades_01`, `trump_21`, `excuse` |
| `suit` | `String` | `spades`, `hearts`, `diamonds`, `clubs`, `trump`, `excuse` |
| `rank` | `int` | `1`–`14` pour les couleurs, `1`–`21` pour les atouts, `0` pour l'Excuse |
| `name` | `String` | Nom long (`As`, `Roi`, `Atout 21`, `Excuse`) |
| `label` | `String` | Libellé affichable (`♠ As`, `✦ 21`) |
| `points` | `int` | Valeur en demi-points |

Valeurs : Roi / Petit / 21 / Excuse = `9` (4,5 pts), Dame = `7`, Cavalier =
`5`, Valet = `3`, autres cartes = `1` (0,5 pt).

### `static func points_text(half_points: int) -> String`

Convertit des demi-points en texte à une décimale : `points_text(9)` → `"4.5"`.

### Exemple

```gdscript
const TarotDeck = preload("res://scripts/core/tarot_deck.gd")

var deck := TarotDeck.create_deck()
print(deck.size())                                # 78
print(deck[0]["id"], " ", deck[0]["label"])       # spades_01 ♠ As
print(TarotDeck.points_text(deck[0]["points"]))   # 0.5
```

---

## `TarotRules`

`class_name TarotRules extends RefCounted`

Règles pures, sans état : coups légaux, comparaison de cartes, choix de l'IA.
Les règles de référence sont décrites dans `docs/REGLES_DUEL.md`.

### `static func legal_indices(hand: Array, current_trick: Array) -> Array[int]`

Indices des cartes jouables dans `hand` selon l'état du pli `current_trick`.

- `hand: Array` — cartes `Dictionary` du joueur.
- `current_trick: Array` — pli en cours, chaque entrée étant
  `{"player": "player"|"ai", "card": Dictionary}`. Peut être vide (entame).

Règles appliquées :

| Situation | Indices retournés |
| --- | --- |
| Pli vide (entame) | Toute la main |
| L'Excuse est à l'entame | Toute la main (aucune obligation) |
| L'Excuse en main | Toujours légale : elle dispense de fournir, de couper et de surcouper |
| Couleur demandée, joueur la possède | Cette couleur, plus l'Excuse |
| Atout demandé, atout supérieur en main | Les atouts supérieurs, plus l'Excuse |
| Atout demandé, pas de surcoupe possible | Tous les atouts, plus l'Excuse |
| Pas la couleur demandée, atouts en main | Les atouts supérieurs au plus haut atout du pli (sinon tous les atouts), plus l'Excuse |
| Pas la couleur demandée, aucun atout | Toute la main (défausse libre) |

Retourne `[]` si la main est vide. La liste retournée est triée par index
croissant.

### `static func winner_index(card_a: Dictionary, card_b: Dictionary) -> int`

Compare deux cartes d'un pli à deux joueurs.

- Retourne `0` si `card_a` remporte le pli, `1` si `card_b` le remporte.

Ordre : l'Excuse ne remporte jamais le pli face à une autre carte ; si les deux
cartes sont l'Excuse, la fonction retourne `0`. Un atout bat une couleur ;
entre deux atouts le rang le plus haut gagne ; entre deux cartes de même
couleur le rang le plus haut gagne ; à égalité c'est `card_a` (index `0`).

### `static func ai_choose_index(hand: Array, legal: Array[int], current_trick: Array) -> int`

IA **normale** (difficulté `"normal"`). Retourne l'index choisi dans `hand`,
ou `-1` si `legal` est vide.

- À l'entame : joue la carte non-atout la plus faible.
- Si le pli peut être gagné : joue la carte gagnante la moins chère en points.
- Sinon : défausse la carte la moins chère.

### `static func ai_choose_index_hard(hand: Array[Dictionary], legal_indices: Array[int], trick: Array[Dictionary]) -> int`

IA **difficile** hors Mode B. Retourne l'index choisi, ou `-1` si
`legal_indices` est vide.

- À l'entame : économise atouts et Excuse, joue la carte non-atout la plus faible.
- Pli gagnable : prend avec la plus petite carte gagnante, en préférant une
  couleur à un atout.
- Pli perdu : défausse la carte la moins coûteuse, réserve les atouts.

### `static func ai_choose_index_mode_b(hand: Array[Dictionary], legal_indices: Array[int], trick: Array[Dictionary], game_state: Dictionary) -> int`

IA difficile **spécialisée Mode B** (pioche), avec mémoire des cartes jouées.
Retourne l'index choisi, ou `-1` si `legal_indices` est vide.

`game_state` doit contenir :

| Clé | Type | Description |
| --- | --- | --- |
| `talon_size` | `int` | Cartes restantes dans la pioche |
| `trumps_played` | `int` | Nombre d'atouts déjà joués |
| `bouts_played` | `int` | Nombre de bouts déjà joués |
| `excuse_played` | `bool` | L'Excuse a-t-elle été posée |
| `points_by_suit` | `Dictionary` | Points déjà joués par couleur |
| `trick_history` | `Array` | Historique des plis (chaque entrée a une clé `plays`) |

L'implémentation actuelle lit `talon_size`, `trumps_played` et
`trick_history` ; les trois autres clés sont fournies par `TarotGame` et
réservées aux évolutions de l'IA.

Trois phases selon `talon_size` :

1. **> 30** (début de donne) : économise les atouts, défausse peu coûteux.
2. **11 à 30** (milieu) : évite de surcouper avec peu d'atouts restants, sinon
   stratégie normale.
3. **≤ 10** (fin) : cherche à gagner au moindre coût et évite de gaspiller les
   atouts supérieurs à 15.

### Exemple

```gdscript
const TarotRules = preload("res://scripts/core/tarot_rules.gd")

var lead := {"suit": "hearts", "rank": 14, "points": 9}
var reply := {"suit": "trump", "rank": 3, "points": 1}
print(TarotRules.winner_index(lead, reply))  # 1 — l'atout coupe

var hand := [{"suit": "hearts", "rank": 2, "points": 1},
             {"suit": "spades", "rank": 14, "points": 9}]
var trick := [{"player": "ai", "card": lead}]
var legal := TarotRules.legal_indices(hand, trick)
print(legal)                                            # [0] — il faut fournir cœur
print(TarotRules.ai_choose_index(hand, legal, trick))   # 0
```

---

## `TarotGame`

`class_name TarotGame extends RefCounted`

État d'une donne : distribution, coups, plis, pioche et résultat.

### Constantes

| Nom | Type | Contenu |
| --- | --- | --- |
| `MODES` | `Dictionary` | Taille de main par mode : `{"A1": 18, "A2": 39, "B": 18}` |

### Propriétés publiques

| Propriété | Type | Description |
| --- | --- | --- |
| `mode` | `String` | Mode courant (`A1`, `A2`, `B`) |
| `player_hand` | `Array[Dictionary]` | Main du joueur |
| `ai_hand` | `Array[Dictionary]` | Main de l'IA |
| `draw_pile` | `Array[Dictionary]` | Talon (Mode B uniquement) |
| `active_deck` | `Array[Dictionary]` | Cartes en jeu pour la donne |
| `current_trick` | `Array[Dictionary]` | Pli en cours (`{"player", "card"}`) |
| `captured` | `Dictionary` | Cartes remportées : `{"player": [], "ai": []}` |
| `points` | `Dictionary` | Points en demi-points par joueur |
| `tricks_won` | `Dictionary` | Plis remportés par joueur |
| `trick_history` | `Array[Dictionary]` | Journal détaillé des plis |
| `leader` | `String` | Joueur qui entame le pli courant |
| `trick_number` | `int` | Numéro du pli courant |
| `last_result` | `String` | Dernier message de résultat affichable |
| `finished` | `bool` | Donne terminée |
| `seed` | `int` | Graine de la donne (`0` = aléatoire) |
| `difficulty` | `String` | `easy`, `normal` ou `hard` |
| `ai_rng` | `RandomNumberGenerator` | RNG de l'IA (mode facile) |
| `known_played_cards` | `Array[String]` | Identifiants des cartes déjà posées |
| `trumps_played` | `int` | Atouts déjà joués |
| `bouts_played` | `int` | Bouts déjà joués |
| `excuse_played` | `bool` | L'Excuse a-t-elle été posée |
| `points_by_suit` | `Dictionary` | Points déjà joués par couleur (sans l'Excuse) |

### Démarrage

#### `func start_game(selected_mode: String) -> void`

Démarre une donne aléatoire. Équivalent à `start_game_with_seed(selected_mode, 0)`.

#### `func start_game_with_seed(selected_mode: String, seed_value: int) -> void`

Démarre une donne reproductible.

- `selected_mode: String` — `A1`, `A2` ou `B` (tout autre valeur retombe sur `A1`).
- `seed_value: int` — graine de distribution et de l'IA ; `0` pour un tirage
  aléatoire.

Distribution par mode : `A1` = 36 cartes tirées du paquet, 18 chacun ; `A2` =
78 cartes, 39 chacun ; `B` = 18 chacun + 42 cartes de talon. Le joueur entame
toujours le premier pli (`leader = "player"`, `trick_number = 0`) : le modèle
ne fait pas alterner l'entameur entre les donnes. La fonction réinitialise
aussi les compteurs de l'IA Mode B.

#### `func set_difficulty(level: String) -> void`

Fixe la difficulté de l'IA. Les valeurs acceptées sont `easy`, `normal` et
`hard` ; toute autre valeur est ignorée.

### Jeu

#### `func can_player_play() -> bool`

`true` si le joueur peut poser une carte maintenant (c'est à lui d'entamer ou
de répondre). `false` si la donne est terminée ou si l'IA doit parler.

#### `func legal_player_indices() -> Array[int]`

Indices jouables dans `player_hand` (voir `TarotRules.legal_indices`).
Retourne `[]` si ce n'est pas au joueur de jouer.

#### `func play_card(who: String, hand_index: int) -> bool`

Pose la carte `hand_index` de la main de `who` (`"player"` ou `"ai"`).

- Retourne `true` si la carte a été posée, `false` si le coup est illégal
  (mauvais tour, index hors main, carte non autorisée, donne terminée).
- Met à jour `known_played_cards`, `trumps_played`, `bouts_played`,
  `excuse_played` et `points_by_suit`, utilisés par l'IA Mode B.

#### `func play_ai_card() -> bool`

Fait jouer l'IA selon `difficulty` : aléatoire (`easy`), `ai_choose_index`
(`normal`), `ai_choose_index_hard` ou `ai_choose_index_mode_b` en Mode B
(`hard`). Retourne `false` si elle ne peut pas jouer.

#### `func sort_player_hand() -> void`

Trie `player_hand` : piques, cœurs, carreaux, trèfles, atouts, Excuse, puis par
rang croissant.

#### `func resolve_trick() -> Dictionary`

Résout le pli courant quand il contient deux cartes.

- Retourne `{"winner": String, "points": int, "cards": Array[String]}` ; les
  points sont le total du pli en demi-points et `cards` les libellés
  `"Toi : ♠ As"`. Retourne `{}` si le pli est incomplet.
- Attribue les points, met à jour `captured`, `tricks_won`, `leader`,
  `trick_history` et `last_result`.
- L'Excuse conserve ses 4,5 points chez celui qui l'a posée.
- En Mode B, le gagnant du pli pioche en premier (une carte chacun), puis la
  donne se termine quand les deux mains et le talon sont vides.

### Résultats

#### `func total_points() -> int`

Total en demi-points des cartes de `active_deck` : `182` pour une donne
complète (modes `A2` et `B`, 78 cartes), variable en `A1` selon les 36 cartes
tirées.

#### `func tricks_total() -> int`

Nombre de plis de la donne (`active_deck.size() / 2`).

#### `func summary() -> Dictionary`

Récapitulatif de fin de donne :

| Clé | Type | Description |
| --- | --- | --- |
| `mode` | `String` | Mode joué |
| `seed` | `int` | Graine utilisée |
| `player_points`, `ai_points` | `int` | Points en demi-points |
| `player_tricks`, `ai_tricks` | `int` | Plis remportés |
| `player_bouts`, `ai_bouts` | `int` | Bouts capturés |
| `winner` | `String` | `player`, `ai` ou `draw` |
| `player_excuse`, `ai_excuse` | `bool` | Possession de l'Excuse |
| `points_by_suit` | `Dictionary` | Points par couleur et par joueur |
| `total_points` | `int` | Points disponibles dans la donne |
| `score_conserved` | `bool` | Les points sont tous attribués |
| `trick_log` | `Array[Dictionary]` | Copie du journal des plis |

#### `func export_trick_history() -> Dictionary`

Retourne `{"mode": String, "seed": int, "tricks": Array[Dictionary]}`, copie
profonde de `trick_history`.

#### `func export_replay() -> Dictionary`

Sérialise la donne pour un replay :

- `seed: int`, `mode: String`, `final_score: Dictionary` ;
- `first_player: String` — reprend `leader` au moment de l'export (ce n'est
  donc pas forcément l'entameur initial) ;
- `bouts: {"player": Array[String], "ai": Array[String]}` — `Excuse`, `Petit`
  et `21` capturés ;
- `tricks: Array[Dictionary]` — `number`, `leader`, `winner`,
  `trick_points`, `player_draw`, `ai_draw` et `bouts_captured`. `player_draw`
  et `ai_draw` valent toujours `null` dans l'implémentation actuelle, et
  `bouts_captured` est un dictionnaire vide (`{"player": [], "ai": []}`).

Convertible en JSON avec `JSON.stringify(game.export_replay())`.

#### `func load_replay(replay_data: Dictionary) -> void`

Point d'entrée réservé au chargement d'un replay. Implémentation actuelle :
no-op (stub), aucune reconstruction d'état.

### Exemple

```gdscript
const TarotGame = preload("res://scripts/core/tarot_game.gd")
const TarotDeck = preload("res://scripts/core/tarot_deck.gd")

var game := TarotGame.new()
game.start_game_with_seed("B", 42)
game.set_difficulty("hard")

while not game.finished:
    if game.can_player_play():
        var legal := game.legal_player_indices()
        game.play_card("player", legal[0])
    else:
        game.play_ai_card()
    if game.current_trick.size() == 2:
        game.resolve_trick()

var result := game.summary()
print("%s — %s : %s / IA : %s" % [
    result["mode"], result["winner"],
    TarotDeck.points_text(result["player_points"]),
    TarotDeck.points_text(result["ai_points"]),
])

var json := JSON.stringify(game.export_replay())
```

---

## `TarotBenchmarkRunner`

`class_name TarotBenchmarkRunner extends RefCounted`

Simulation en masse, utilisée par `scripts/tools/run_benchmark.gd`.

### `static func generate_csv(game_count: int = 100, seed_start: int = 20261202, mode: String = "", diff1: String = "hard", diff2: String = "normal") -> String`

Joue `game_count` donnes (borné à 1–10000) avec les graines
`seed_start + offset`.

- `mode: String` — `A1`, `A2` ou `B` pour ne jouer qu'un mode ; toute autre
  valeur (dont `""`, le défaut) joue les trois modes.
- `diff1: String` — difficulté du joueur (`"hard"` par défaut).
- `diff2: String` — difficulté de l'IA (`"normal"` par défaut).

Retourne un CSV dont la première ligne est l'en-tête :

```
mode,seed_start,games,avg_tricks,avg_player_points,avg_ai_points,ties_percent,avg_player_bouts,avg_ai_bouts,avg_duration_ms
```

`avg_tricks` est le nombre moyen de plis joués par donne ; `avg_player_points`
et `avg_ai_points` sont en points (demi-points divisés par 2) ;
`ties_percent` est le pourcentage d'égalités ; `avg_duration_ms` la durée
moyenne d'une donne. En cas de coup illégal ou de boucle anormale, la fonction
retourne une ligne `ERROR,<mode>,<seed>,<raison>`.

### Exemple

```gdscript
const TarotBenchmarkRunner = preload("res://scripts/core/benchmark_runner.gd")

var csv := TarotBenchmarkRunner.generate_csv(50, 1234, "B")
print(csv.split("\n")[0])  # en-tête CSV
```

---

## Correspondance avec les noms de la fiche de mission

La mission F4 décrit quelques signatures cibles ; l'implémentation actuelle
utilise des noms différents. Table de correspondance :

| Signature de la fiche | Équivalent réel |
| --- | --- |
| `TarotGame.setup_mode_a1(seed, diff_p1, diff_p2)` | `start_game_with_seed("A1", seed)` puis `set_difficulty(diff)` |
| `TarotGame.setup_mode_a2(seed, diff_p1, diff_p2)` | `start_game_with_seed("A2", seed)` puis `set_difficulty(diff)` |
| `TarotGame.setup_mode_b(seed, diff_p1, diff_p2)` | `start_game_with_seed("B", seed)` puis `set_difficulty(diff)` |
| `TarotGame.play_trick(player_card_idx)` | `play_card("player", idx)` + `play_ai_card()` + `resolve_trick()` |
| `TarotGame.play_full_game()` | boucle `while not game.finished` (voir `TarotBenchmarkRunner.generate_csv`) |
| `TarotGame.export_replay() -> String` | `export_replay() -> Dictionary`, à passer à `JSON.stringify()` |
| `TarotGame.load_replay(json)` | `load_replay(replay_data: Dictionary)` (stub) |

Le modèle ne gère qu'un seul niveau de difficulté par partie (`difficulty`) :
les deux paramètres `diff_p1` / `diff_p2` de la fiche n'ont pas d'équivalent
dans `TarotGame` ; `TarotBenchmarkRunner.generate_csv` accepte en revanche une
difficulté par camp (`diff1`, `diff2`).
