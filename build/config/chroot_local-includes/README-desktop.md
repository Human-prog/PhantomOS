# Phase 2 desktop chroot local-includes
#
# These files are copied into the live root filesystem during the build.
# They supplement the hooks (999-phantomos-desktop.chroot) which run at
# build time inside the chroot.

# No extra files here yet - desktop config is installed by the hook.
# The hook installs:
#   - /usr/bin/phantomos-settings
#   - /usr/share/applications/phantomos-settings.desktop
#   - /usr/share/backgrounds/phantomos/phantomos-wallpaper.svg
#   - /etc/xdg/xfce4/... (desktop defaults)
