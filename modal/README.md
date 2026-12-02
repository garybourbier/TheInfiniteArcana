# Agent de code sur Modal

## Choix recommandé

- **Agent qui modifie le dépôt :** Qwen Code CLI, déjà présent sur la machine
  (`qwen --version` a renvoyé `0.24.0`). Il lit/édite le dépôt local et lance
  les commandes de validation.
- **Modèle servi sur GPU :** `Qwen/Qwen3-Coder-30B-A3B-Instruct-FP8` via vLLM.
- **GPU initial :** un L40S (48 GB), contexte limité à 32K pour garder de la
  marge mémoire. Le modèle FP8 fait environ 31 GB et prend en charge les appels
  d'outils. Si le démarrage échoue par manque de VRAM, essayer `A100-80GB` et
  conserver le même modèle.

Le Qwen3-Coder-Next est une alternative plus ambitieuse pour les longues tâches
agentiques, mais ses 80B paramètres totaux en FP8 et son déploiement multi-GPU
sont disproportionnés pour ce prototype et son budget. Commencer avec le 30B
FP8, puis ne changer de modèle que si les missions montrent une limite précise.

## Estimation de coût GPU

Au tarif Modal affiché au moment de la préparation, le L40S coûte environ
**1,99 $ par heure GPU**, soit **59,72 $ pour 30 heures GPU**, hors CPU, mémoire,
sortie réseau et éventuels démarrages. Les crédits et conditions du compte
Modal peuvent modifier le total. La tarification est à la seconde ; arrêter
l'endpoint hors des sessions et le laisser redescendre à zéro pendant les
pauses. Réserver **23,5 heures** aux missions et garder **6,5 heures** pour les
reprises, le débogage et le contrôle final.

Trente heures GPU ne garantissent pas à elles seules que le prototype sera
terminé : le temps d'inférence dépend des appels, des pauses et des reprises.
Les validations Godot consomment surtout du CPU et doivent être faites sur la
machine locale ; Modal sert ici le modèle de code.

## Préparation Modal (une fois)

Dans un environnement Python où `modal` est installé et authentifié :

```sh
python -m pip install modal
modal setup
```

Créer dans le tableau de bord Modal un secret nommé
`infinite-arcana-model-auth` avec une variable `MODEL_API_KEY`. Utiliser une clé
longue générée aléatoirement. Le serveur vLLM vérifie cette clé sur chaque
requête. Ne pas inscrire la valeur dans Git, une commande shell, un journal ou
un fichier du dépôt.

Depuis la racine du dépôt, démarrer l'endpoint de développement :

```sh
modal serve modal/serve.py
```

La première mise en route télécharge le modèle et peut durer plusieurs
minutes. Modal affiche l'URL de base de l'API ; conserver cette URL pour la
session. `scaledown_window=180` arrête le GPU après trois minutes sans requête.
Arrêter le processus `modal serve` à la fin de la session.

## Connecter Qwen Code à l'endpoint

Dans un autre terminal, définir les variables pour la session courante (ne pas
les ajouter à `.env` suivi par Git) :

```sh
export OPENAI_BASE_URL="https://URL_MODAL_AFFICHEE/v1"
export OPENAI_API_KEY="CLE_MODEL_API_KEY"
export OPENAI_MODEL="Qwen/Qwen3-Coder-30B-A3B-Instruct-FP8"
qwen --auth-type openai --model "$OPENAI_MODEL"
```

Dans Qwen Code, ouvrir une mission à la fois depuis `missions/INDEX.md`,
examiner les modifications proposées et approuver les commandes de test. Ne
pas employer un mode d'approbation globale. Une fois la mission acceptée,
demander un commit, puis arrêter Modal si l'on fait une pause.

## Budget

Le budget proposé suppose **un seul L40S** et 23,5 heures de sessions de modèle
plus 6,5 heures de réserve. Vérifier la consommation GPU dans Modal après chaque
mission ; ne pas enchaîner automatiquement les prompts. À 24 heures consommées,
arrêter et faire le bilan avant d'utiliser la réserve. Le compte Modal ne
dispose pas forcément d'un plafond automatique par projet : le suivi du budget
est une étape obligatoire.

