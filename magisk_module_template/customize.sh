#!/system/bin/sh
# F1/F2 Custom Shortcut Magisk module customization
REMOVE="/system/framework/oat/arm/services.art"
set_perm_recursive "$MODPATH" 0 0 0755 0644
chcon -R u:object_r:system_file:s0 "$MODPATH" 2>/dev/null || true
