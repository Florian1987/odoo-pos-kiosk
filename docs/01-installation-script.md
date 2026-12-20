# 1. Installation automatisée et reconfiguration

## Prérequis système

* Une installation vierge de **Debian 12 (Bookworm) ou Debian 13 (Trixie)** sans environnement de bureau (installation
  serveur minimale avec utilitaires usuels du système).
* Une connexion Internet active lors de l'installation pour télécharger le dépôt GitHub et les paquets APT.
* Les écrans physiques branchés sur la machine avant de lancer l'assistant (permet la détection automatique des ports
  `HDMI-1`, `HDMI-2`, etc.).

## Mode 1 : Installation interactive depuis GitHub (Recommandé)

1. Connectez-vous sur la machine et passez en `root` (`su -` ou `sudo -i`).
2. Installez `git` (absent d'une Debian minimale vierge), clonez le dépôt GitHub et lancez l'assistant :
   ```bash
   apt update && apt install -y git
   git clone https://github.com /opt/odoo-pos-kiosk
   cd /opt/odoo-pos-kiosk
   chmod +x install.sh
   ./install.sh
   ```
   *(Cloner dans `/opt/odoo-pos-kiosk` permet de conserver le script proprement sur la machine pour les futures
   reconfigurations ou mises à jour via `git pull`).*

3. Suivez les étapes de l'assistant graphique en mode texte :
    * **Utilisateurs :** Définissez le nom du compte kiosque (défaut : `kiosk`) et le compte administrateur autorisé en
      SSH (ex. `si`).
    * **Odoo 18 :** Saisissez l'URL de votre instance et choisissez d'activer ou non l'ouverture automatique de
      l'affichage client.
    * **Écrans :** Sélectionnez le port de l'écran caissier, activez si besoin l'écran client et indiquez sa position
      (`right-of`).
    * **Périphériques :** Activez le tactile USB et/ou l'impression USB via CUPS.
4. Validez le redémarrage en fin d'installation.

## Mode 2 : Installation silencieuse (Déploiement en masse)

Pour automatiser le déploiement sans interaction :

1. Copiez et adaptez le modèle de configuration :
   ```bash
   cp /opt/odoo-pos-kiosk/config/kiosk.conf.example /tmp/kiosk.conf
   nano /tmp/kiosk.conf
   ```
2. Lancez l'installation silencieuse :
   ```bash
   /opt/odoo-pos-kiosk/install.sh --unattended --config /tmp/kiosk.conf
   ```

## Mode 3 : Reconfiguration à chaud ou mise à jour

* **Modifier une option :** Relancez simplement `sudo /opt/odoo-pos-kiosk/install.sh` pour ouvrir le **Menu central de
  maintenance** (activer le tactile, ajouter un écran client, changer l'URL Odoo, etc.).
* **Mettre à jour les scripts depuis GitHub :**
  ```bash
  cd /opt/odoo-pos-kiosk && sudo git pull && sudo ./install.sh
  ```
