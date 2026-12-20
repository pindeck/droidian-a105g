#!/bin/sh
# Auto-start minimal Android 11 vendor LXC + APEX mounts for SM-A105G
killall plymouthd 2>/dev/null || true
chmod 666 /dev/ion /dev/mali0 2>/dev/null || true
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

lxc-info -n android 2>/dev/null | grep -q RUNNING || \
  lxc-start -d -n android \
    -s "lxc.cap.drop=mac_admin mac_override sys_boot" \
    -s "lxc.console.path=none" \
    -s "lxc.tty.max=0" \
    -s "lxc.mount.entry=/run/vinit vendor/etc/init none bind,ro 0 0" \
    -l INFO -o /android/cache/lxc-live.log

i=0
while [ $i -lt 30 ]; do
  lxc-info -n android 2>/dev/null | grep -q RUNNING && break
  sleep 1; i=$((i+1))
done
sleep 2

lxc-attach -n android -- /system/bin/mount -t selinuxfs selinuxfs /sys/fs/selinux 2>/dev/null || true

mountpoint -q /apex/com.android.runtime || mount -o bind /system/apex/com.android.runtime /apex/com.android.runtime
mountpoint -q /apex/com.android.vndk.v30 || mount -o bind /system/apex/com.android.vndk.current /apex/com.android.vndk.v30
mountpoint -q /apex/com.android.i18n || mount -o bind /system/apex/com.android.i18n /apex/com.android.i18n
mountpoint -q /apex/com.android.art || mount -o bind /system/apex/com.android.art.release /apex/com.android.art

i=0
while [ $i -lt 20 ]; do
  ps -ef | grep -q "[v]ndservicemanager" && ps -ef | grep -q "[c]omposer@2.1" && break
  lxc-attach -n android -- /system/bin/mount -t selinuxfs selinuxfs /sys/fs/selinux 2>/dev/null || true
  sleep 1; i=$((i+1))
done
