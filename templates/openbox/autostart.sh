#!/bin/sh
. /etc/kiosk.conf

# 1. Configuration de l'affichage (avec rotation sur les 4 axes pour les 2 écrans)
if [ "$ENABLE_CLIENT_SCREEN" = "true" ]; then
  xrandr --output "$SCREEN_POS_OUTPUT" --auto --rotate "${SCREEN_POS_ROTATION:-normal}" --primary \
         --output "$SCREEN_CLIENT_OUTPUT" --auto --rotate "${SCREEN_CLIENT_ROTATION:-normal}" --"$SCREEN_CLIENT_POSITION" "$SCREEN_POS_OUTPUT"
else
  xrandr --output "$SCREEN_POS_OUTPUT" --auto --rotate "${SCREEN_POS_ROTATION:-normal}" --primary
fi

xset s off
xset -dpms
xset s noblank
numlockx on 2>/dev/null || true

sleep "${XRANDR_SETTLE_DELAY:-1}"

# 2. Détecter les dimensions réelles (après rotation) et choisir l'image adaptée à chaque écran
get_output_res() {
  xrandr | grep "^$1 connected" | grep -oE '[0-9]+x[0-9]+' | head -n1
}

select_image_for_screen() {
  res="$1"
  w=$(echo "$res" | cut -d'x' -f1)
  h=$(echo "$res" | cut -d'x' -f2)

  if [ -n "$w" ] && [ -n "$h" ] && [ "$w" -lt "$h" ]; then
    if [ -n "$STANDBY_IMAGE_PORTRAIT" ] && [ -s "$STANDBY_IMAGE_PORTRAIT" ]; then
      echo "$STANDBY_IMAGE_PORTRAIT"; return
    elif [ -s "/etc/kiosk-assets/standby-portrait-default.png" ]; then
      echo "/etc/kiosk-assets/standby-portrait-default.png"; return
    fi
  fi

  if [ -n "$STANDBY_IMAGE" ] && [ -s "$STANDBY_IMAGE" ]; then
    echo "$STANDBY_IMAGE"
  elif [ -s "/etc/kiosk-assets/standby-default.png" ]; then
    echo "/etc/kiosk-assets/standby-default.png"
  fi
}


POS_RES=$(get_output_res "$SCREEN_POS_OUTPUT")
POS_WIDTH=$(echo "$POS_RES" | cut -d'x' -f1)
IMG_POS=$(select_image_for_screen "$POS_RES")

if [ "$ENABLE_CLIENT_SCREEN" = "true" ]; then
  CLIENT_RES=$(get_output_res "$SCREEN_CLIENT_OUTPUT")
  CLIENT_WIDTH=$(echo "$CLIENT_RES" | cut -d'x' -f1)
  CLIENT_HEIGHT=$(echo "$CLIENT_RES" | cut -d'x' -f2)
  IMG_CLIENT=$(select_image_for_screen "$CLIENT_RES")

  if [ -n "$IMG_POS" ] && [ -n "$IMG_CLIENT" ]; then
    xwallpaper --output "$SCREEN_POS_OUTPUT" --zoom "$IMG_POS" \
               --output "$SCREEN_CLIENT_OUTPUT" --zoom "$IMG_CLIENT"
  fi
else
  if [ -n "$IMG_POS" ]; then
    xwallpaper --output "$SCREEN_POS_OUTPUT" --zoom "$IMG_POS"
  fi
fi


# 3. Calibrage automatique des dalles tactiles USB sur l'écran caissier (suit automatiquement la rotation)
if [ "$ENABLE_TOUCHSCREEN" = "true" ]; then
  for id in $(xinput list | grep "slave  pointer" | grep -oE 'id=[0-9]+' | cut -d= -f2); do
    if xinput list-props "$id" 2>/dev/null | grep -q "Coordinate Transformation Matrix"; then
      xinput map-to-output "$id" "$SCREEN_POS_OUTPUT"
    fi
  done
fi

# 4. Lancement de Firefox ESR en mode Kiosque
firefox-esr --kiosk --profile "/home/${KIOSK_USER}/firefox-profile" "$URL_POS" &

# 5. Surveillance et déplacement de la fenêtre d'affichage client sur l'écran 2
if [ "$ENABLE_CLIENT_SCREEN" = "true" ]; then
  POS_WIDTH=$(xrandr | grep "^$SCREEN_POS_OUTPUT connected" | grep -oE '[0-9]+x[0-9]+' | head -n1 | cut -d'x' -f1)
  CLIENT_RES=$(xrandr | grep "^$SCREEN_CLIENT_OUTPUT connected" | grep -oE '[0-9]+x[0-9]+' | head -n1)
  CLIENT_WIDTH=$(echo "$CLIENT_RES" | cut -d'x' -f1)
  CLIENT_HEIGHT=$(echo "$CLIENT_RES" | cut -d'x' -f2)

  (
    MOVED_WINDOWS=""
    while true; do
      sleep "${WINDOW_WATCH_INTERVAL:-1}"
      WINDOWS=$(wmctrl -l | awk '{print $1}')
      COUNT=$(echo "$WINDOWS" | grep -c "0x")

      if [ "$COUNT" -ge 2 ]; then
        WIN_CLIENT=$(echo "$WINDOWS" | tail -n 1)
        case "$MOVED_WINDOWS" in
          *"$WIN_CLIENT"*) ;;
          *)
            wmctrl -i -r "$WIN_CLIENT" -b remove,fullscreen,maximized_vert,maximized_horz
            sleep 0.2
            wmctrl -i -r "$WIN_CLIENT" -e "0,${POS_WIDTH},0,${CLIENT_WIDTH:-1920},${CLIENT_HEIGHT:-1080}"
            sleep 0.2
            wmctrl -i -r "$WIN_CLIENT" -b add,fullscreen
            MOVED_WINDOWS="$MOVED_WINDOWS $WIN_CLIENT"
            ;;
        esac
      else
        MOVED_WINDOWS=""
      fi
    done
  ) &
fi

