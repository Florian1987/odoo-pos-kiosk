#!/bin/bash
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF_FILE="/etc/kiosk.conf"
UNATTENDED=false
CUSTOM_CONF=""

# Parse arguments
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --unattended) UNATTENDED=true ;;
        --config) CUSTOM_CONF="$2"; shift ;;
        --reconfigure) ;; # Géré automatiquement si $CONF_FILE existe
        *) echo "Option inconnue : $1"; exit 1 ;;
    esac
    shift
done

if [ "$EUID" -ne 0 ]; then
    echo "Erreur : Ce script doit être exécuté en tant que root (sudo ./install.sh)."
    exit 1
fi

# Valeurs par défaut
KIOSK_USER="kiosk"
ADMIN_USER="si"
URL_POS="https://odoo.com"
AUTO_OPEN_CLIENT_DISPLAY=false
SCREEN_POS_OUTPUT="HDMI-1"
SCREEN_POS_ROTATION="normal"
ENABLE_CLIENT_SCREEN=true
SCREEN_CLIENT_OUTPUT="HDMI-2"
SCREEN_CLIENT_POSITION="right-of"
SCREEN_CLIENT_ROTATION="normal"
STANDBY_IMAGE_PORTRAIT="/etc/kiosk-assets/standby-portrait.png"
STANDBY_IMAGE="/etc/kiosk-assets/standby.png"
ENABLE_TOUCHSCREEN=true
ENABLE_USB_PRINTER=false
XRANDR_SETTLE_DELAY=1
WINDOW_WATCH_INTERVAL=1

# Charger la configuration existante si présente
if [ -n "$CUSTOM_CONF" ] && [ -f "$CUSTOM_CONF" ]; then
    . "$CUSTOM_CONF"
elif [ -f "$CONF_FILE" ]; then
    . "$CONF_FILE"
fi

# Détection des sorties vidéo connectées via sysfs
detect_outputs() {
    local outputs=()
    for p in /sys/class/drm/card*-*; do
        if [ -f "$p/status" ] && [ "$(cat "$p/status" 2>/dev/null)" = "connected" ]; then
            # Convertir card0-HDMI-A-1 -> HDMI-1, card0-DP-1 -> DP-1
            local raw_name
            raw_name=$(basename "$p" | sed -E 's/^card[0-9]+-//; s/-A-/-/')
            outputs+=("$raw_name" "Écran connecté")
        fi
    done
    if [ ${#outputs[@]} -eq 0 ]; then
        outputs=("HDMI-1" "Port par défaut 1" "HDMI-2" "Port par défaut 2" "DP-1" "DisplayPort 1")
    fi
    echo "${outputs[@]}"
}
save_config() {
    cat << EOF > "$CONF_FILE"
# Configuration générée par odoo-pos-kiosk
KIOSK_USER="$KIOSK_USER"
ADMIN_USER="$ADMIN_USER"
URL_POS="$URL_POS"
AUTO_OPEN_CLIENT_DISPLAY=$AUTO_OPEN_CLIENT_DISPLAY
SCREEN_POS_OUTPUT="$SCREEN_POS_OUTPUT"
SCREEN_POS_ROTATION="$SCREEN_POS_ROTATION"
ENABLE_CLIENT_SCREEN=$ENABLE_CLIENT_SCREEN
SCREEN_CLIENT_OUTPUT="$SCREEN_CLIENT_OUTPUT"
SCREEN_CLIENT_POSITION="$SCREEN_CLIENT_POSITION"
SCREEN_CLIENT_ROTATION="$SCREEN_CLIENT_ROTATION"
STANDBY_IMAGE_PORTRAIT="$STANDBY_IMAGE_PORTRAIT"
STANDBY_IMAGE="$STANDBY_IMAGE"
ENABLE_TOUCHSCREEN=$ENABLE_TOUCHSCREEN
ENABLE_USB_PRINTER=$ENABLE_USB_PRINTER
XRANDR_SETTLE_DELAY=$XRANDR_SETTLE_DELAY
WINDOW_WATCH_INTERVAL=$WINDOW_WATCH_INTERVAL
EOF
    chmod 644 "$CONF_FILE"
}

configure_users_ui() {
    KIOSK_USER=$(whiptail --title "Utilisateur Kiosque" --inputbox "Nom de l'utilisateur système dédié au kiosque :" 10 60 "$KIOSK_USER" 3>&1 1>&2 2>&3)
    while true; do
        ADMIN_USER=$(whiptail --title "Administrateur local & SSH" --inputbox "Nom de l'utilisateur administrateur (non-root) autorisé en SSH et sudo :" 10 60 "$ADMIN_USER" 3>&1 1>&2 2>&3)
        if [ -n "$ADMIN_USER" ] && [ "$ADMIN_USER" != "root" ] && [ "$ADMIN_USER" != "$KIOSK_USER" ]; then
            break
        fi
        whiptail --msgbox "L'utilisateur admin ne peut pas être vide, ni 'root', ni '$KIOSK_USER'." 8 60
    done
}

configure_odoo_ui() {
    URL_POS=$(whiptail --title "URL Odoo 18" --inputbox "URL complète de l'instance Odoo :" 10 65 "$URL_POS" 3>&1 1>&2 2>&3)
    if whiptail --title "Affichage Client Odoo" --yesno "Activer l'ouverture automatique de la fenêtre d'affichage client à l'ouverture d'une session de caisse ?" 10 65; then
        AUTO_OPEN_CLIENT_DISPLAY=true
    else
        AUTO_OPEN_CLIENT_DISPLAY=false
    fi
}

configure_screens_ui() {
    local output_list
    read -ra output_list <<< "$(detect_outputs)"
    SCREEN_POS_OUTPUT=$(whiptail --title "Écran Principal (Caissier)" --menu "Sélectionnez le port vidéo de l'écran caissier :" 15 60 5 "${output_list[@]}" 3>&1 1>&2 2>&3)
    SCREEN_POS_ROTATION=$(whiptail --title "Orientation de l'écran caissier" --menu "Sélectionnez la rotation physique de l'écran caissier :" 15 65 4 \
            "normal" "Paysage standard (0°)" \
            "inverted" "Paysage inversé / tête en bas (180°)" \
            "left" "Portrait - tourné à gauche (90°)" \
            "right" "Portrait - tourné à droite (270°)" 3>&1 1>&2 2>&3)

    if whiptail --title "Second Écran (Client)" --yesno "Activer un second écran pour l'affichage client ?" 10 60; then
        ENABLE_CLIENT_SCREEN=true
        SCREEN_CLIENT_OUTPUT=$(whiptail --title "Écran Client" --menu "Sélectionnez le port vidéo de l'écran client :" 15 60 5 "${output_list[@]}" 3>&1 1>&2 2>&3)
        SCREEN_CLIENT_POSITION=$(whiptail --title "Position de l'écran client" --menu "Où se situe l'écran client par rapport à l'écran caissier ?" 15 60 4 \
            "right-of" "À droite (recommandé)" \
            "left-of" "À gauche" \
            "above" "Au-dessus" \
            "below" "En dessous" 3>&1 1>&2 2>&3)
        SCREEN_CLIENT_ROTATION=$(whiptail --title "Orientation de l'écran client" --menu "Sélectionnez la rotation physique de l'écran client :" 15 65 4 \
            "normal" "Paysage standard (0°)" \
            "inverted" "Paysage inversé / tête en bas (180°)" \
            "left" "Portrait - tourné à gauche (90°)" \
            "right" "Portrait - tourné à droite (270°)" 3>&1 1>&2 2>&3)
    else
        ENABLE_CLIENT_SCREEN=false
    fi
}

configure_peripherals_ui() {
    if whiptail --title "Écran Tactile" --yesno "L'écran caissier est-il tactile (USB) ?" 10 60; then
        ENABLE_TOUCHSCREEN=true
    else
        ENABLE_TOUCHSCREEN=false
    fi

    if whiptail --title "Imprimante Tickets USB" --yesno "Utilisez-vous une imprimante tickets connectée en USB nécessitant CUPS et l'impression silencieuse ?\n(Choisissez Non pour une imprimante réseau Epson ePOS)" 12 65; then
        ENABLE_USB_PRINTER=true
    else
        ENABLE_USB_PRINTER=false
    fi
}

apply_system_configuration() {
    echo ">>> Installation des paquets système requis..."
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    local pkgs=(xserver-xorg xserver-xorg-legacy x11-xserver-utils xinit openbox firefox-esr wmctrl xdotool dbus-x11 libpam-systemd feh numlockx xterm sudo openssh-server systemd-timesyncd)

    if [ "$ENABLE_TOUCHSCREEN" = "true" ]; then
        pkgs+=(xserver-xorg-input-libinput xinput)
    fi
    if [ "$ENABLE_USB_PRINTER" = "true" ]; then
        pkgs+=(cups printer-driver-escpr)
    fi

    apt-get install --no-install-recommends -y "${pkgs[@]}"

    echo ">>> Configuration de l'heure (Europe/Paris) et NTP..."
    timedatectl set-timezone Europe/Paris || true
    systemctl enable --now systemd-timesyncd || true

    echo ">>> Création et vérification des utilisateurs ($KIOSK_USER & $ADMIN_USER)..."
    if ! id "$KIOSK_USER" &>/dev/null; then
        adduser --disabled-password --gecos "" "$KIOSK_USER"
    fi
    usermod -aG video,audio,input "$KIOSK_USER"

    if ! id "$ADMIN_USER" &>/dev/null; then
        echo "Création de l'utilisateur administrateur $ADMIN_USER..."
        adduser --gecos "" "$ADMIN_USER"
    fi
    usermod -aG sudo "$ADMIN_USER"

    echo ">>> Déploiement Xorg et Auto-login systemd..."
    cp "$REPO_DIR/templates/xorg/Xwrapper.config" /etc/X11/Xwrapper.config
    mkdir -p /etc/X11/xorg.conf.d
    cp "$REPO_DIR/templates/xorg/10-novtswitch.conf" /etc/X11/xorg.conf.d/10-novtswitch.conf

    mkdir -p /etc/systemd/system/getty@tty1.service.d
    sed "s/{{KIOSK_USER}}/$KIOSK_USER/g" "$REPO_DIR/templates/systemd/autologin.conf.tpl" > /etc/systemd/system/getty@tty1.service.d/autologin.conf

    local kiosk_home="/home/$KIOSK_USER"
    cat << 'EOF' > "$kiosk_home/.bash_profile"
if [ -z "$DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec startx
fi
EOF
    echo "exec openbox-session" > "$kiosk_home/.xinitrc"

    echo ">>> Configuration Openbox..."
    mkdir -p "$kiosk_home/.config/openbox"
    cp "$REPO_DIR/templates/openbox/autostart.sh" "$kiosk_home/.config/openbox/autostart"
    chmod +x "$kiosk_home/.config/openbox/autostart"
    sed "s/{{ADMIN_USER}}/$ADMIN_USER/g" "$REPO_DIR/templates/openbox/rc.xml.tpl" > "$kiosk_home/.config/openbox/rc.xml"

    echo ">>> Configuration Firefox ESR Kiosk..."
    mkdir -p /etc/firefox-esr/policies
    cp "$REPO_DIR/templates/firefox/policies.json" /etc/firefox-esr/policies/policies.json

    mkdir -p "$kiosk_home/firefox-profile"
    cp "$REPO_DIR/templates/firefox/user.js" "$kiosk_home/firefox-profile/user.js"
    if [ "$ENABLE_USB_PRINTER" = "true" ]; then
        echo 'user_pref("print.always_print_silent", true);' >> "$kiosk_home/firefox-profile/user.js"
    fi

    if [ "$AUTO_OPEN_CLIENT_DISPLAY" = "true" ]; then
        mkdir -p /usr/lib/firefox-esr/defaults/pref
        cp "$REPO_DIR/templates/firefox/autoconfig.js" /usr/lib/firefox-esr/defaults/pref/autoconfig.js
        cp "$REPO_DIR/templates/firefox/odoo-kiosk.cfg" /usr/lib/firefox-esr/odoo-kiosk.cfg
    else
        rm -f /usr/lib/firefox-esr/defaults/pref/autoconfig.js /usr/lib/firefox-esr/odoo-kiosk.cfg
    fi

    echo ">>> Images d'attente et gestion alimentation..."
    mkdir -p /etc/kiosk-assets
    if [ -f "$REPO_DIR/assets/standby-default.png" ]; then
        cp "$REPO_DIR/assets/standby-default.png" /etc/kiosk-assets/standby-default.png
    fi
    if [ -f "$REPO_DIR/assets/standby-portrait-default.png" ]; then
        cp "$REPO_DIR/assets/standby-portrait-default.png" /etc/kiosk-assets/standby-portrait-default.png
    fi

    # Arrêt propre au bouton power physique
    sed -i 's/^#HandlePowerKey=.*/HandlePowerKey=poweroff/' /etc/systemd/logind.conf || true

    echo ">>> Durcissement SSH..."
    mkdir -p /etc/ssh/sshd_config.d
    sed "s/{{ADMIN_USER}}/$ADMIN_USER/g" "$REPO_DIR/templates/ssh/99-hardening.conf.tpl" > /etc/ssh/sshd_config.d/99-hardening.conf
    sshd -t && systemctl reload ssh || true

    chown -R "$KIOSK_USER:$KIOSK_USER" "$kiosk_home"
    save_config
    echo ">>> Installation et configuration terminées avec succès !"
}

# Exécution principale
if [ "$UNATTENDED" = "true" ]; then
    apply_system_configuration
    exit 0
fi

if [ ! -f "$CONF_FILE" ]; then
    # Assistant d'installation initiale
    whiptail --title "Installation Odoo 18 POS Kiosk" --msgbox "Bienvenue dans l'assistant de configuration du terminal Point de Vente.\nAppuyez sur Entrée pour configurer le poste." 10 65
    configure_users_ui
    configure_odoo_ui
    configure_screens_ui
    configure_peripherals_ui
    apply_system_configuration
    if whiptail --title "Redémarrage" --yesno "Installation terminée. Voulez-vous redémarrer le poste maintenant ?" 10 60; then
        reboot
    fi
else
    # Menu central de reconfiguration
    while true; do
        CHOICE=$(whiptail --title "Configuration Odoo POS Kiosk" --menu "Choisissez une section à modifier :" 18 65 7 \
            "1" "Utilisateurs système ($KIOSK_USER / $ADMIN_USER)" \
            "2" "URL Odoo & Affichage client auto ($URL_POS)" \
            "3" "Écrans ($SCREEN_POS_OUTPUT / Double écran : $ENABLE_CLIENT_SCREEN)" \
            "4" "Périphériques (Tactile : $ENABLE_TOUCHSCREEN / Imprimante USB : $ENABLE_USB_PRINTER)" \
            "5" "Appliquer la configuration maintenant" \
            "6" "Appliquer et redémarrer le poste" \
            "0" "Quitter sans appliquer" 3>&1 1>&2 2>&3) || exit 0
        case $CHOICE in
            1) configure_users_ui ;;
            2) configure_odoo_ui ;;
            3) configure_screens_ui ;;
            4) configure_peripherals_ui ;;
            5) apply_system_configuration; whiptail --msgbox "Configuration appliquée." 8 45 ;;
            6) apply_system_configuration; reboot ;;
            0) exit 0 ;;
        esac
    done
fi
