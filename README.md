# Odoo 18 POS Kiosk (Debian)

Solution open source clé en main pour transformer un mini-PC sous **Debian minimale (sans interface graphique)** en terminal Point de Vente (PDV) **Odoo 18** verrouillé et autonome.

## Fonctionnalités principales

* **Double écran natif (sans IoT Box) :** Gestion automatique de l'écran caissier et de l'affichage client (*The same device* en mode local) avec image d'attente personnalisable (« Caisse fermée » / logo de la coopérative).
* **Support écran tactile USB :** Détection et calibrage automatique sur l'écran caissier uniquement (multi-marques via `libinput`).
* **Autonomie & Persistence :** Connexion automatique au démarrage, mémorisation sécurisée de la session/identifiants Odoo, activation du pavé numérique (`NumLock`) et synchronisation horaire NTP.
* **Sécurité & Verrouillage :** Navigation verrouillée (Firefox ESR Kiosk + politiques d'entreprise), blocage des raccourcis système (`Alt+F4`, `Ctrl+Alt+Fx`), raccourci secret administrateur protégé par mot de passe (`Ctrl+Alt+Shift+T`), et durcissement SSH (`root` interdit).
* **Déploiement flexible :** Installateur interactif (`whiptail`), mode silencieux (`--unattended`) ou menu de reconfiguration à chaud (`--reconfigure`).

## Démarrage rapide

```bash
git clone https://github.com/Florian1987/odoo-pos-kiosk.git
cd odoo-pos-kiosk
sudo chmod +x install.sh
sudo ./install.sh
```

## Documentation complète

1. [Installation automatisée et reconfiguration](docs/01-installation-script.md)
2. [Installation manuelle pas-à-pas](docs/02-installation-manuelle.md)
3. [Architecture technique, sécurité et configuration Odoo 18](docs/03-architecture-et-securite.md)
4. [Exploitation, périphériques (imprimante, TPE, douchette) et clonage](docs/04-exploitation-peripheriques-clonage.md)
