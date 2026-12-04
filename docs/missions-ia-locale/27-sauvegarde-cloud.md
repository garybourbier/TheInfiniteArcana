# Mission 27 — Sauvegarde Cloud & Sync Multi-device

## Objectif
Sauvegarde automatique chiffrée, sync entre appareils, replay partageable.

## Tâches

### 1. Stockage local robuste
- `save_manager.gd` : format JSON + schema versioning
- Slots : 10 manuels + 1 auto + 1 cloud
- Intégrité : checksum SHA256, réparation auto si corrompu
- Migration : upgrader saves v1 → v2 transparente

### 2. Cloud sync (optionnel, opt-in)
- Backend : WebDAV (Nextcloud/ownCloud) ou S3-compatible
- Chiffrement : AES-256-GCM côté client (clé dérivée PBKDF2)
- Conflits : last-write-wins + merge manuel si divergence
- Offline-first : queue locale, sync au retour connexion

### 3. Replay partageable
- Format `.tarotreplay` : JSON compressé (zstd)
- Contenu : seed, actions, timestamps, résultat, métadonnées
- Export : fichier + lien court (si serveur dispo)
- Import : drag-drop dans menu → rejoue instantané

### 4. Spectateur mode
- `spectator.gd` : rejoindre partie en cours (read-only)
- Latence < 200ms (WebRTC data channel)
- Overlay commentaires (chat texte uniquement)

## Fichiers à créer/modifier
- `scripts/save/save_manager.gd` (nouveau)
- `scripts/save/cloud_sync.gd` (nouveau)
- `scripts/save/replay_format.gd` (nouveau)
- `scripts/net/spectator.gd` (nouveau)
- `scenes/ui/save_load_menu.tscn` (refactor)

## Critères de validation
- [ ] Save/Load < 200ms
- [ ] Sync chiffré bout-en-bout
- [ ] Replay < 50 KB / partie
- [ ] Import replay → résultat identique
- [ ] Offline → online : sync sans perte