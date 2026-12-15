#!/vendor/bin/sh

rootfs="/data/vendor/lrootfs"
init="pcsysmgr"
lrootfs_dns_file="$rootfs/etc/resolv.conf"
log_file="$rootfs/mnt/pcsys/log/lrootfs.log"
flag_file="$rootfs/unpack.ok"

# losetup img to loop
do_bind()
{
    local try_time=50
    local do_time=0
    local img_path=null
    local old_devices=$(losetup -a | grep $1 | awk -F: '{print $1}')
    if [ ! -z $old_devices ]; then
        losetup -d $old_devices
    fi

    while [ $(getprop vendor.zuxos.pcengine.mount.start) -eq 1 ]
    do
        sleep 0.05
    done

    # Path replacement
    if [ "$1" = "usr" ]; then
        img_path=/vendor/etc/assets/usrimg
    elif [ "$1" = "kingsoft" ]; then
        img_path=$rootfs/kingsoftimg
    elif [ "$1" = "net.cnki.cajviewer" ]; then
        img_path=$rootfs/cajimg
    elif [ "$1" = "com.zwsoft.zwcad2026" ]; then
      img_path=$rootfs/cadimg
    elif [ "$1" = "zwcadpersonal" ]; then
        img_path=$rootfs/zwcadimg
    fi
    if [ -z "$img_path" ] || [ ! -f "$img_path" ] || [ ! -s "$img_path" ]; then
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: $img_path is not exist" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: $img_path is not exist"
        return
    fi
    # try losetup -r
    while [ $do_time -le $try_time ]
    do
        get_devices=$(losetup -f)
        losetup -r $get_devices $img_path
        if [ $? -eq 0 ]; then
            setprop vendor.zuxos.pcengine.img.loopdevice $get_devices
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): losetup -r $get_devices $img_path success" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): losetup -r $get_devices $img_path success"
            return
        fi
        ((do_time++))
        sleep 0.02
    done
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: bind $1 failed" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: bind $1 failed"
}

# start umount img
do_umount()
{
    local try_time=50
    local do_time=0
    local img_umount_path=null
    # Path replacement
    if [ "$1" = "usr" ]; then
        img_umount_path=$rootfs/usr
    elif [ "$1" = "kingsoft" ]; then
        img_umount_path=$rootfs/opt/kingsoft
    elif [ "$1" = "net.cnki.cajviewer" ]; then
        img_umount_path=$rootfs/opt/apps/net.cnki.cajviewer
    elif [ "$1" = "com.zwsoft.zwcad2026" ]; then
        img_umount_path=$rootfs/opt/apps/com.zwsoft.zwcad2026
        img_path=$rootfs/cadimg
    elif [ "$1" = "zwcadpersonal" ]; then
        img_umount_path=$rootfs/opt/apps/zwcadpersonal
        img_path=$rootfs/zwcadimg
    fi
    # try umount
    while [ $do_time -le $try_time ]
    do
        umount $img_umount_path
        if [ $? -eq 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): umount $img_umount_path success" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): umount $img_umount_path success"
            return
        fi
        ((do_time++))
        sleep 0.02
    done
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: umount $1 failed" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: umount $1 failed"
}

# start mount img
do_mount()
{
    local img_mount_path=null
    # Path replacement
    if [ "$1" = "usr" ]; then
        img_mount_path=$rootfs/usr
        img_path=/vendor/etc/assets/usrimg
    elif [ "$1" = "kingsoft" ]; then
        img_mount_path=$rootfs/opt/kingsoft
        img_path=$rootfs/kingsoftimg
    elif [ "$1" = "net.cnki.cajviewer" ]; then
        img_mount_path=$rootfs/opt/apps/net.cnki.cajviewer
        img_path=$rootfs/cajimg
    elif [ "$1" = "com.zwsoft.zwcad2026" ]; then
        img_mount_path=$rootfs/opt/apps/com.zwsoft.zwcad2026
        img_path=$rootfs/cadimg
    elif [ "$1" = "zwcadpersonal" ]; then
        img_mount_path=$rootfs/opt/apps/zwcadpersonal
        img_path=$rootfs/zwcadimg
    fi
    if [ ! -f $img_path ]; then
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: $img_path is not exist" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: $img_path is not exist"
        return
    fi
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start mount $img_mount_path" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start mount $img_mount_path"
    setprop vendor.zuxos.pcengine.img.mountpath $img_mount_path
    setprop vendor.zuxos.pcengine.mount.start 1

    # Check kingsoftimg mount results
    if [ "$1" = "kingsoft" ]; then
        mount_success=0
        for i in `seq 1 10`; do
            if mount | grep -q ${img_mount_path}; then
                mount_success=1
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees." >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees."
                # kingsoftimg mount success
                setprop vendor.zuxos.pcengine.kingsoft.mount 0
                break
            fi
            # wait 100ms
            sleep 0.1
        done

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success."
        if [ "$mount_success" = "0" ]; then
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, md5sum cajimg = $(md5sum $rootfs/cajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, du -sh cajimg = $(du -sh $rootfs/cajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, Check if the image is damaged: file $rootfs/cajimg = $(file $rootfs/cajimg)" >> $log_file
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it."
            rm -f /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
            touch /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
            chmod 666 /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
            # kingsoftimg mount failed
            setprop vendor.zuxos.pcengine.kingsoft.mount 1
        fi
    fi
    # Check cajimg mount results
    if [ "$1" = "caj" ]; then
        mount_success=0
        for i in `seq 1 10`; do
            if mount | grep -q ${img_mount_path}; then
                mount_success=1
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees." >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees."
                # cajimg mount success
                setprop vendor.zuxos.pcengine.caj.mount 0
                break
            fi
            # wait 100ms
            sleep 0.1
        done

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success."
        if [ "$mount_success" = "0" ]; then
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, md5sum zwcadimg = $(md5sum $rootfs/zwcajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, du -sh zwcadimg = $(du -sh $rootfs/zwcadimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, Check if the image is damaged: file $rootfs/zwcadimg = $(file $rootfs/zwcadimg)" >> $log_file
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it."
            rm -f /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
            touch /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
            chmod 666 /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
            # cajimg mount failed
            setprop vendor.zuxos.pcengine.caj.mount 1
        fi
    fi

    # Check cajimg mount results
    if [ "$1" = "com.zwsoft.zwcad2026" ]; then
        mount_success=0
        for i in `seq 1 10`; do
            if mount | grep -q ${img_mount_path}; then
                mount_success=1
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees." >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees."
                # cajimg mount success
                setprop vendor.zuxos.pcengine.cad.mount 0
                break
            fi
            # wait 100ms
            sleep 0.1
        done

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success."
        if [ "$mount_success" = "0" ]; then
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, md5sum cadimg = $(md5sum $rootfs/cajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, du -sh cadimg = $(du -sh $rootfs/cajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, Check if the image is damaged: file $rootfs/cadimg = $(file $rootfs/cadimg)" >> $log_file
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it."
            rm -f /data/vendor/lrootfs/cadimg /data/vendor/lrootfs/cadimg.md5 /data/vendor/lrootfs/cadimg.version
            touch /data/vendor/lrootfs/cadimg /data/vendor/lrootfs/cadimg.md5 /data/vendor/lrootfs/cadimg.version
            chmod 666 /data/vendor/lrootfs/cadimg /data/vendor/lrootfs/cadimg.md5 /data/vendor/lrootfs/cadimg.version
            # cadimg mount failed
            setprop vendor.zuxos.pcengine.cad.mount 1
        fi
    fi

    #Check zwcad
    if [ "$1" = "zwcadpersonal" ]; then
        mount_success=0
        for i in `seq 1 10`; do
            if mount | grep -q ${img_mount_path}; then
                mount_success=1
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees." >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees."
                # cajimg mount success
                setprop vendor.zuxos.pcengine.zwcad.mount 0
                break
            fi
            # wait 100ms
            sleep 0.1
        done

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success."
        if [ "$mount_success" = "0" ]; then
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, md5sum zwcadimg = $(md5sum $rootfs/zwcajimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, du -sh zwcadimg = $(du -sh $rootfs/zwcadimg)." >> $log_file
            # echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, Check if the image is damaged: file $rootfs/zwcadimg = $(file $rootfs/zwcadimg)" >> $log_file
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it."
            rm -f /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
            touch /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
            chmod 666 /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
            # cadimg mount failed
            setprop vendor.zuxos.pcengine.zwcad.mount 1
        fi
    fi

    #Check usr
    if [ "$1" = "usr" ]; then
        mount_success=0
        for i in `seq 1 10`; do
            if mount | grep -q ${img_mount_path}; then
                mount_success=1
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees." >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path sucees."
                break
            fi
            # wait 100ms
            sleep 0.1
        done

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount mount_success:$mount_success."
        if [ "$mount_success" = "0" ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): mount $img_mount_path failed, reset it."
        fi
    fi
}

# set container version
set_ver()
{
    local lrootfs_version=$(cat $rootfs/etc/version.txt | sed 's/rootfs-\([0-9]*\)\.tgz/\1/')
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup env_version: $lrootfs_version" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup env_version: $lrootfs_version"
    setprop ro.vendor.zuxos.pcengine.lrootfs.version $lrootfs_version
}

# set container dns
set_con_dns()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setup dns" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setup dns"
    local lrootfs_dns=$(getprop vendor.zuxos.pcengine.lrootfs.dns)
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): get dns $lrootfs_dns" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): get dns $lrootfs_dns"
    local tmp_dns_file="/data/vendor/lrootfs/mnt/pcsys/log/resolv.conf.pcsys.$$"
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): apply dns to $lrootfs_dns_file" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): apply dns to $lrootfs_dns_file"
        echo "nameserver 114.114.114.114" > "$tmp_dns_file"
        if [ $? -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to write default nameserver to $tmp_dns_file" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to write default nameserver to $tmp_dns_file"
            rm -f "$tmp_dns_file"
            return 1
        fi

        for dns in $lrootfs_dns; do
            echo "nameserver $dns" >> "$tmp_dns_file"
            if [ $? -ne 0 ]; then
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to add nameserver $dns" >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to add nameserver $dns"
                rm -f "$tmp_dns_file"
                return 1
            fi
        done

        chown root:root "$lrootfs_dns_file" 2>> $log_file
        local chown_rc=$?
        if [ $chown_rc -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chown $lrootfs_dns_file to root:root, rc=$chown_rc" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chown $lrootfs_dns_file to root:root, rc=$chown_rc"
        fi

        chmod 644 "$lrootfs_dns_file" 2>> $log_file
        local chmod_rc=$?
        if [ $chmod_rc -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chmod 644 $lrootfs_dns_file, rc=$chmod_rc" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chmod 644 $lrootfs_dns_file, rc=$chmod_rc"
        fi

        cp -f "$tmp_dns_file" "$lrootfs_dns_file" 2>> $log_file
        local cp_rc=$?
        if [ $cp_rc -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to replace $lrootfs_dns_file from $tmp_dns_file" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to replace $lrootfs_dns_file from $tmp_dns_file"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): cp return code=$cp_rc" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): cp return code=$cp_rc"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): current selinux context=$(id -Z 2>/dev/null)" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): current selinux context=$(id -Z 2>/dev/null)"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): target file status=$(ls -lZ "$lrootfs_dns_file" 2>/dev/null)" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): target file status=$(ls -lZ "$lrootfs_dns_file" 2>/dev/null)"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): target dir status=$(ls -ldZ "$(dirname "$lrootfs_dns_file")" 2>/dev/null)" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): target dir status=$(ls -ldZ "$(dirname "$lrootfs_dns_file")" 2>/dev/null)"
            rm -f "$tmp_dns_file"
            return 1
        else
            chmod 644 "$lrootfs_dns_file"
            chown root:root "$lrootfs_dns_file"
        fi

        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup dns success, resolv.conf=$(cat "$lrootfs_dns_file" 2>/dev/null | tr '\n' ';')" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup dns success, resolv.conf=$(cat "$lrootfs_dns_file" 2>/dev/null | tr '\n' ';')"
        rm -f "$tmp_dns_file"
}

set_dir_per()
{
    # for wps fonts
    mkdir -p $rootfs/home/zuxos/.local/share/Kingsoft/office6/docerFonts
    chown 7200:7200 -R $rootfs/home/zuxos
    [ ! -f $log_file ] && touch $log_file
    chown 7200:7200 -R $rootfs/mnt/pcsys
    chmod 666 $log_file
    chown 7200:7200 -R $rootfs/run/user
    chmod 777 -R $rootfs/home/
}

reset_wps_files()
{
    if [[ ! -e "/data/vendor/lrootfs/kingsoftimg"
          || ! -e "/data/vendor/lrootfs/kingsoftimg.md5"
          || ! -e "/data/vendor/lrootfs/kingsoftimg.version" ]]; then
        rm -f /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
        touch /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
        chmod 666 /data/vendor/lrootfs/kingsoftimg /data/vendor/lrootfs/kingsoftimg.md5 /data/vendor/lrootfs/kingsoftimg.version
    fi
}

reset_caj_files()
{
    if [[ ! -e "/data/vendor/lrootfs/cajimg"
          || ! -e "/data/vendor/lrootfs/cajimg.md5"
          || ! -e "/data/vendor/lrootfs/cajimg.version" ]]; then
        rm -f /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
        touch /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
        chmod 666 /data/vendor/lrootfs/cajimg /data/vendor/lrootfs/cajimg.md5 /data/vendor/lrootfs/cajimg.version
    fi
}

reset_cad_files()
{
    if [[ ! -e "/data/vendor/lrootfs/zwcadimg"
          || ! -e "/data/vendor/lrootfs/zwcadimg.md5"
          || ! -e "/data/vendor/lrootfs/zwcadimg.version" ]]; then
        rm -f /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
        touch /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
        chmod 666 /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
    fi
}

reset_zwcad_files()
{
    if [[ ! -e "/data/vendor/lrootfs/zwcadimg"
          || ! -e "/data/vendor/lrootfs/zwcadimg.md5"
          || ! -e "/data/vendor/lrootfs/zwcadimg.version" ]]; then
        rm -f /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
        touch /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
        chmod 666 /data/vendor/lrootfs/zwcadimg /data/vendor/lrootfs/zwcadimg.md5 /data/vendor/lrootfs/zwcadimg.version
    fi
}

config_base_env()
{
    if [ "$(stat -c %a "$rootfs/root")" != "755" ]; then
        chmod 755 "$rootfs/root"
    fi
    if [ "$(stat -c %a "$rootfs/home")" != "777" ]; then
        chmod -R 777 "$rootfs/home"
    fi
    
    local appconfig_filepath="$rootfs/home/zuxos/.config/"
    local apps_filename="Kingsoft user-dirs.dirs"
    # file backup
    for app in $apps_filename
    do
        if [ -d "$appconfig_filepath/$app" ]; then
            rm -rf $appconfig_filepath/$app-bak
            mv $appconfig_filepath/$app $appconfig_filepath/$app-bak
        fi
    done

    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): remove symble links first"
    find $rootfs -type l|xargs rm -f
    # tar lrootfs.tgz
    local exclude_dirs="etc/cups run/cups var/log/cups var/cache/cups var/spool/cups"
    local cmd="tar -zx -mf /vendor/etc/assets/$1 -C $rootfs "
    cmd="$cmd --exclude kingsoftimg* --exclude edrawmaximg* --exclude zwcadimg*  --exclude cajimg*"
    for dir in $exclude_dirs
    do
        if [ -d $rootfs/$dir ]; then
            cmd="$cmd --exclude $dir"
        fi
    done
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): cmd is:$cmd"
    lines=$($cmd 2>&1)
    if [ $? -eq 0 ]; then
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): root_file_system tar success" >> $log_file
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): root_file_system tar success" > $flag_file
        sync
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): root_file_system tar success"
    else
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): root_file_system tar failed" >> $log_file
        length=${#lines}
        start=0
        while [ $length -ge 1000 ];
        do
            log -t "pcsys log:" "${lines:$start:1000}"
            log -t "pcsys log:" "===-------------------------------------------------------"
            length=($length-1000)
            start=($start+1000)

        done
        log -t "pcsys log:" "${lines:$start}"
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): root_file_system tar failed"
        rm -f $flag_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): delete flag file returns: $?"
    fi

    # restore file
    for app in $apps_filename
    do
        if [ -d "$appconfig_filepath/$app-bak" ]; then
            rm -rf $appconfig_filepath/$app
            mv $appconfig_filepath/$app-bak $appconfig_filepath/$app
        fi
    done

    # hosts
    if [ -e "$rootfs/etc/hosts" ]; then
        echo "127.0.0.1 localhost" > $rootfs/etc/hosts
    fi

    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): config_base_env end" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): config_base_env end"

    # dns
    set_con_dns
    setprop vendor.zuxos.pcengine.rootfs_ready 1
}

check_if_config_base_env()
{
    local version_file="$rootfs/etc/version.txt"
    local old_env_version=$(cat $rootfs/etc/version.txt)
    local latest_env_version=$(basename "$(ls /vendor/etc/assets/lrootfs*.tgz)")
    if [ -f $version_file ]; then
        if [ "$old_env_version" \< "$latest_env_version" ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start update the root file system" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start update the root file system"
            rm -f $flag_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): remove flag file for update returns: $?"
            config_base_env $latest_env_version
        else
            if [ ! -f $flag_file ]; then
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): flag file not exist, last untar maybe failed?"
                config_base_env $latest_env_version
            fi
        fi
    else
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setting up the root file system" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setting up the root file system"
        config_base_env $latest_env_version
    fi
    reset_wps_files
    reset_caj_files
    reset_cad_files
    reset_zwcad_files
}

release_base_env()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start mount imgs" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start mount imgs"
    rm -rf $rootfs/tmp/*
    mkdir -p $rootfs/tmp/pcsys/rdp
    chmod -R 0755 $rootfs/tmp/pcsys

    set_ver
    if [ "$1" = "base" ]; then
        mkfifo /dev/pcsys/ads
        chmod 777 /dev/pcsys/ads
        chown root:7200 /dev/pcsys/ads
    fi
}

start_pcsys()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start pcsys" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start pcsys"
    rm /dev/pcsys/rdp/fast_channel
    rm /dev/pcsys/rdp/fast_server
    rm /dev/pcsys/rdp/fast_client
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): rm node result:$?" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): rm node result:$?"

    rm -rf $rootfs/home/zuxos/core
    export TMPDIR=/dev/pcsys/rdp
    # start container
    chroot $rootfs /bin/su - root -c /bin/pcsysmgr
}

mon_heartbeat()
{
    local pcengine_health=$(getprop vendor.zuxos.pcengine.health)
    local check_count=$(getprop vendor.zuxos.pcengine.heartbeat)
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Start healthcheck: $check_count with health: $pcengine_health" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Start healthcheck: $check_count with health: $pcengine_health"
    while [ $pcengine_health -gt 0 ]
    do
        ((pcengine_health--))
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Set health-- : $pcengine_health and sleep 60s" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Set health-- : $pcengine_health and sleep 60s"
        setprop vendor.zuxos.pcengine.health $pcengine_health
        sleep 60
        ((check_count++))
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Set check++ : $check_count and Start next healthcheck" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Set check++ : $check_count and Start next healthcheck"
        setprop vendor.zuxos.pcengine.heartbeat $check_count
        pcengine_health=$(getprop vendor.zuxos.pcengine.health)
    done
    if [ $pcengine_health -eq 0 ]; then
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Stop container for health : $pcengine_health and End healthcheck" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Stop container for health : $pcengine_health and End healthcheck"
        setprop vendor.zuxos.pcengine.container.start 0
    fi
}

update_imgs()
{
    # which img will be update
    local update_app_name=$(getprop vendor.zuxos.pcengine.app.update)
    local if_update_running=$(getprop vendor.zuxos.pcengine.update.state)
    local img_mount_path=null
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Start update img: $update_app_name." >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Start update img: $update_app_name."
    # Path replacement
    if [ "$update_app_name" = "kingsoft" ]; then
        img_mount_path=$rootfs/opt/kingsoft
    elif [ "$update_app_name" = "caj" ]; then
        img_mount_path=$rootfs/opt/apps/net.cnki.cajviewer
    elif [ "$update_app_name" = "com.zwsoft.zwcad2026" ]; then
        img_mount_path=$rootfs/opt/apps/com.zwsoft.zwcad2026
    elif [ "$update_app_name" = "zwcadpersonal" ]; then
        img_mount_path=$rootfs/opt/apps/zwcadpersonal
    fi
    while [ "$if_update_running" = "running" ]
    do
        sleep 0.5
        if_update_running=$(getprop vendor.zuxos.pcengine.update.state)
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Wait for update end." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Wait for update end."
    done
    setprop vendor.zuxos.pcengine.update.state running
    # umount img
    if mount | grep -q $img_mount_path; then
        do_umount $update_app_name
    fi
    # losetup img
    do_bind $update_app_name
    # mount img
    do_mount $update_app_name

    setprop vendor.zuxos.pcengine.update.state end
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Update $update_app_name end." >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Update $update_app_name end."
}

app_cleanup()
{
    local clean_app_name=$(getprop vendor.zuxos.pcengine.app.clean)
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start cleanup app data $clean_app_name" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start cleanup app data $clean_app_name"

    if [ "$clean_app_name" = "kingsoft" ]; then
        clean_dir="Kingsoft"
        rm -rf $rootfs/home/zuxos/.config/$clean_dir
        cp -raf $rootfs/root/.config/$clean_dir $rootfs/home/zuxos/.config/
        chmod 777 -R $rootfs/home/zuxos/.config/$clean_dir
        chown 7200:7200 -R $rootfs/home/zuxos/.config/$clean_dir
    elif [ "$clean_app_name" = "net.cnki.cajviewer" ]; then
        clean_dir="net.cnki.cajviewer"
        rm -rf $rootfs/home/zuxos/Documents/TTKN/cajviewer/public.db
    elif [ "$clean_app_name" = "com.zwsoft.zwcad2026" ]; then
        clean_dir="com.zwsoft.zwcad2026"
    elif [ "$clean_app_name" = "zwcadpersonal" ]; then
        clean_dir="zwcadpersonal"
        rm -rf $rootfs/home/zuxos/.config/ZWSOFT/
        chmod 777 -R $rootfs/home/zuxos/.config
        rm -rf $rootfs/home/zuxos/.local/share/ZWSOFT/
        rm -rf $rootfs/home/zuxos/.local/share/ZWCAD/
        chmod 777 -R $rootfs/home/zuxos/.local/share/
        rm -rf $rootfs/tablet/ZUXOS/ZWSOFT/
        chmod 777 -R $rootfs/tablet/ZUXOS/
    else
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: please check which app need be clean" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): error: please check which app need be clean"
        return
    fi

    # 在 PCEngine binderDied 中已处理应用断开连接的逻辑
    # setprop vendor.zuxos.pcengine.container.start 0
    setprop vendor.zuxos.pcengine.app.cleandone $clean_app_name
}

unistall_app()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start uninstall app" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start uninstall app"
    local uninstall_app_name=$(getprop vendor.zuxos.pcengine.app.uninstall)
    # clean app data
    setprop vendor.zuxos.pcengine.app.clean $uninstall_app_name

    # umount img
    do_umount $uninstall_app_name
}

set_timezone()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setup container timezone" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start setup container timezone"

    # ensure usrimg mounted
    local usrimg_mount_path=$rootfs/usr
    for i in `seq 1 100`; do
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): set_timezone usrimg round: $i." >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): set_timezone usrimg round: $i."
        ls $rootfs/usr/share/zoneinfo
        if [ "$?" = "0" ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): set_timezone usrimg mounted." >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): set_timezone usrimg mounted."
            break
        fi

        # 等待 500ms
        sleep 0.5
    done

        local timezone
        timezone=$(getprop persist.sys.timezone)
        [ -z "$timezone" ] && return 1
        local tz_src="$rootfs/usr/share/zoneinfo/$timezone"
        local tz_dst="$rootfs/etc/localtime"
        [ ! -e "$tz_src" ] && return 1

        if [ -L "$tz_dst" ]; then
            rm -f "$tz_dst" 2>>"$log_file"
            if [ $? -ne 0 ]; then
                echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to remove timezone symlink $tz_dst" >> $log_file
                log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to remove timezone symlink $tz_dst"
                return 1
            fi
        fi

        cp -f "$tz_src" "$tz_dst" 2>>"$log_file"
        local cp_rc=$?
        if [ $cp_rc -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to copy timezone file from $tz_src to $tz_dst, rc=$cp_rc" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): ERROR - failed to copy timezone file from $tz_src to $tz_dst, rc=$cp_rc"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): current selinux context=$(id -Z 2>/dev/null)" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): current selinux context=$(id -Z 2>/dev/null)"
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): target file status=$(ls -lZ "$tz_dst" 2>/dev/null)" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): target file status=$(ls -lZ "$tz_dst" 2>/dev/null)"
            return 1
        fi

        chmod 644 "$tz_dst" 2>>"$log_file"
        if [ $? -ne 0 ]; then
            echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chmod 644 $tz_dst" >> $log_file
            log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): WARN - failed to chmod 644 $tz_dst"
        fi
        echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup timezone success, timezone=$timezone" >> $log_file
        log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): setup timezone success, timezone=$timezone"
}

inspect_lrootfs()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): check imgs mount_state" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): check imgs mount_state"
    local imgs_mount_path="$rootfs/usr $rootfs/opt/kingsoft $rootfs/opt/apps/net.cnki.cajviewer $rootfs/opt/apps/zwcadpersonal"
    for path in $imgs_mount_path
    do
        if ! mount | grep -q $path; then
            imgname=$(basename "$path")
            do_bind $imgname
            do_mount $imgname
        fi
    done
}

reset_lrootfs()
{
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): start reset container env" >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): start reset container env"
    setprop vendor.zuxos.pcengine.container.start 0
    rm -rf $rootfs/{boot,etc,media,mnt,root,run,src,srv,tmp,var,bin,lib,sbin}
    check_if_config_base_env
    release_base_env reset
    setprop vendor.zuxos.pcengine.container.reset.state 1
}

enable_channel()
{
    # Activate data channel
    echo start > /dev/pcsys/ads
}

if [ "$1" = "check_if_config_base_env" ]; then
    check_if_config_base_env
    set_dir_per
    release_base_env base
elif [ "$1" = "start_pcsys" ]; then
    inspect_lrootfs
    set_timezone
    start_pcsys
elif [ "$1" = "mon_heartbeat" ]; then
    mon_heartbeat
elif [ "$1" = "update_imgs" ]; then
    update_imgs
elif [ "$1" = "app_cleanup" ]; then
    app_cleanup
elif [ "$1" = "unistall_app" ]; then
    unistall_app
elif [ "$1" = "set_con_dns" ]; then
    set_con_dns
elif [ "$1" = "set_timezone" ]; then
    set_timezone
elif [ "$1" = "reset_lrootfs" ]; then
    reset_lrootfs
elif [ "$1" = "reset_wps_files" ]; then
    reset_wps_files
elif [ "$1" = "reset_caj_files" ]; then
    reset_caj_files
elif [ "$1" = "reset_cad_files" ]; then
    reset_cad_files
elif [ "$1" = "reset_zwcad_files" ]; then
    reset_zwcad_files
elif [ "$1" = "enable_channel" ]; then
    enable_channel
else
    echo "$(date +%Y-%m-%d_%H:%M:%S.%3N): Please use the correct parameters: $1." >> $log_file
    log -t "pcsys log" "$(date +%Y-%m-%d_%H:%M:%S.%3N): Please use the correct parameters: $1."
fi
