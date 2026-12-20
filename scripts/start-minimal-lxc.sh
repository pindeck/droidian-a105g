#!/bin/sh
# Minimal Android 11 vendor LXC bring-up for SM-A105G (Exynos 7884B)
set -e

mkdir -p /run/vinit /android/apex /android/odm /android/vendor_dlkm
rm -rf /run/vinit/* /dev/__properties__/* /dev/socket/*

for f in vndservicemanager.rc \
         android.hardware.graphics.allocator@2.0-service.rc \
         android.hardware.graphics.composer@2.1-service.rc \
         android.hardware.configstore@1.1-service.rc \
         android.hardware.light@2.0-service.samsung.rc; do
  [ -f "/android/vendor/etc/init/$f" ] && cp "/android/vendor/etc/init/$f" /run/vinit/
done

mountpoint -q /android/apex || mount -t tmpfs tmpfs /android/apex
mountpoint -q /var/lib/lxc/android/rootfs/vendor || mount -o bind /android/vendor /var/lib/lxc/android/rootfs/vendor

lxc-start -d -n android \
  -s 'lxc.cap.drop=mac_admin mac_override sys_boot' \
  -s 'lxc.console.path=none' \
  -s 'lxc.tty.max=0' \
  -s 'lxc.mount.entry=/run/vinit vendor/etc/init none bind,ro 0 0' \
  -l INFO -o /android/cache/lxc-live.log

sleep 4
lxc-info -n android
