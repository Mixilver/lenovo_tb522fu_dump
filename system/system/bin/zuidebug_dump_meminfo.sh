#!/system/bin/sh
umask 022

current=`date "+%Y-%m-%d-%H_%M_%S"`

# 'meminfo_${current}' should not be changed for file sort by TreeSet in AppProfiler.
pid=$(getprop sys.zuidebug.dump_pid_meminfo)
# BEGIN Lenovo, jiangzhao1, 2025/05/21, LSSIB-14789, add dmabuf_dump when memory is low
dmabuf_dump -a > /data/anr/dmabuf_${current}.txt
# End LSSIB-14789
if [[ -n "$pid" ]] && [[ "$pid" -gt 0 ]]; then
    dumpsys -t 20 meminfo $pid -a > /data/anr/meminfo_${current}_${pid}.txt
    setprop sys.zuidebug.dump_pid_meminfo -1
    logcat -b all -d > /data/anr/log_${current}_${pid}.txt
else
    dumpsys -t 20 meminfo -a > /data/anr/meminfo_${current}.txt
fi

if [ "`getprop ro.config.lgsi.signoff`" = "true" ]; then
    rm -f /data/anr/dmabuf_*.txt
    rm -f /data/anr/meminfo_*.txt
    rm -f /data/anr/log_*.txt
fi