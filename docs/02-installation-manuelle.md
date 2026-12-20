# 2. Procédure d'installation manuelle pas-à-pas

Ce guide détaille toutes les opérations réalisées par `install.sh` si vous souhaitez monter le système manuellement.

## 1. Installation des paquets Debian

```bash
apt update && apt install --no-install-recommends -y \
  xserver-xorg xserver-xorg-legacy x11-xserver-utils xinit openbox \
  firefox-esr wmctrl xdotool dbus-x11 libpam-systemd \
  xserver-xorg-input-libinput xinput feh numlockx xterm sudo openssh-server
```

## 2. Création des utilisateurs

```bash
adduser --disabled-password --gecos "" kiosk
usermod -aG video,audio,input kiosk

adduser --gecos "" si
usermod -aG sudo si
```

## 3. Configuration de Xorg et démarrage automatique

1. Autoriser le démarrage de Xorg par l'utilisateur kiosque (`/etc/X11/Xwrapper.config`) :
   ```ini
   allowed_users=anybody
   needs_root_rights=yes
   ```
2. Bloquer le changement de console virtuelle `Ctrl+Alt+Fx` (`/etc/X11/xorg.conf.d/10-novtswitch.conf`) :
   ```apache
   Section "ServerFlags"
       Option "DontVTSwitch" "true"
   EndSection
   ```
3. Configurer l'auto-login sur `tty1` (`/etc/systemd/system/getty@tty1.service.d/autologin.conf`) :
   ```ini
   [Service]
   ExecStart=
   ExecStart=-/sbin/agetty --autologin kiosk --noclear %I \$TERM
   ```
4. Lancer Xorg à la connexion de `kiosk` (`/home/kiosk/.bash_profile` et `.xinitrc`) :
   ```bash
   echo 'if [ -z "\(DISPLAY" ] && [ "\)(tty)" = "/dev/tty1" ]; then exec startx; fi' > /home/kiosk/.bash_profile
   echo 'exec openbox-session' > /home/kiosk/.xinitrc
   ```

## 4. Déploiement de la configuration et des scripts

1. Copiez `config/kiosk.conf.example` vers `/etc/kiosk.conf` et adaptez les variables.
2. Copiez `templates/openbox/autostart.sh` vers `/home/kiosk/.config/openbox/autostart` (`chmod +x`).
3. Copiez `templates/openbox/rc.xml.tpl` vers `/home/kiosk/.config/openbox/rc.xml` en remplaçant `{{ADMIN_USER}}` par
   `si`.
4. Copiez `templates/firefox/policies.json` vers `/etc/firefox-esr/policies/policies.json`.
5. Copiez `templates/firefox/user.js` vers `/home/kiosk/firefox-profile/user.js`.
6. Appliquez les droits : `chown -R kiosk:kiosk /home/kiosk`.

## 5. Durcissement SSH

Créez `/etc/ssh/sshd_config.d/99-hardening.conf` :

```sshconfig
PermitRootLogin no
AllowUsers si
```

Puis rechargez SSH : `sshd -t && systemctl reload ssh`.
