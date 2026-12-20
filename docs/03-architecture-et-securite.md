# 3. Architecture technique, sécurité et configuration Odoo 18

## Chaîne de démarrage du système

1. **Systemd (`getty@tty1`)** connecte automatiquement l'utilisateur `kiosk` sur la console locale.
2. **`.bash_profile`** détecte `tty1` et exécute `startx`, qui lance **Xorg** puis **Openbox** (via `.xinitrc`).
3. **Openbox (`autostart`)** lit `/etc/kiosk.conf`, configure l'affichage étendu (`xrandr`), affiche l'image d'attente
   (`feh`), calibre le tactile USB (`xinput map-to-output`) uniquement sur l'écran caissier, puis lance **Firefox ESR**
   en mode `--kiosk`.
4. **Synchronisation locale Odoo 18 :** Lors de l'ouverture de la fenêtre pop-up d'affichage client (mode *The same
   device*), la boucle `wmctrl` détecte l'apparition de la 2e fenêtre, retire son état plein écran, la déplace aux
   coordonnées `X = largeur_ecran_1` et la repasse en plein écran sur le moniteur 2. La communication passe par la
   mémoire locale du navigateur (zéro latence, fonctionne même en cas de micro-coupure réseau).

## Mesures de sécurité en place

* **Navigateur verrouillé :** Mode `--kiosk` sans barre d'adresse ni onglets ; politiques `policies.json` interdisant
  l'accès à `about:config`, aux outils de développement (`F12`), à la navigation privée et à l'inspection des mots de
  passe enregistrés.
* **Environnement bureau verrouillé :** Openbox n'affiche aucune barre des tâches ni menu au clic droit. `DontVTSwitch`
  empêche le basculement sur les terminaux texte.
* **Accès maintenance protégé :** La combinaison **`Ctrl + Alt + Shift + T`** ouvre un terminal `xterm` demandant
  immédiatement le mot de passe de l'administrateur (`su - si`). L'accès SSH est interdit à `root` et `kiosk`.

## Configuration requise côté Odoo 18

1. **Option Affichage Client :** Dans *Point de Vente > Configuration > Paramètres > Écrans connectés*, cochez
   **Affichage client** et sélectionnez **Sur le même appareil** (*The same device*).
2. **Isolation par caisse (1 compte = 1 caisse) :**
    * Nommez chaque caisse et son utilisateur dédié de manière identique (ex. `PDV 01`).
    * Créez un groupe Odoo `Restriction Kiosque PDV` regroupant tous les utilisateurs de caisses.
    * Créez une **Règle d'enregistrement** sur le modèle `Point of Sale Configuration` (`pos.config`) appliquée
      uniquement à ce groupe avec le domaine :
      ```python
      [('name', '=', user.name)]
      ```
