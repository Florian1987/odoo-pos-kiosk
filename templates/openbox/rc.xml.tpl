<?xml version="1.0" encoding="UTF-8"?>
<openbox_config xmlns="http://openbox.org">
  <resistance>
    <strength>10</strength>
    <screen_edge_strength>20</screen_edge_strength>
  </resistance>
  <focus>
    <focusNew>yes</focusNew>
    <followMouse>no</followMouse>
  </focus>
  <desktops>
    <number>1</number>
  </desktops>
  <keyboard>
    <!-- Raccourci Admin : Ctrl + Alt + Shift + T (exige le mot de passe de ADMIN_USER) -->
    <keybind key="C-A-S-t">
      <action name="Execute">
        <command>xterm -fa 'Monospace' -fs 12 -e "su - {{ADMIN_USER}}"</command>
      </action>
    </keybind>
  </keyboard>
  <mouse>
    <!-- Désactivation du menu clic droit sur le bureau -->
    <context name="Root">
    </context>
  </mouse>
</openbox_config>
