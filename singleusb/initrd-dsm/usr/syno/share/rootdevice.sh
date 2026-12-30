RootRawDevice=$(/bin/grep -oE '[ ]*root=[^ ]*' -- /proc/cmdline | /bin/cut -d= -f2)
RootRaidDevice=/dev/md0

GetRootDevice()
{
        if [ -b /dev/synorbd_system ]; then
                echo "/dev/synorbd_system"
        elif [ -b "$RootRawDevice" ]; then
                echo "$RootRawDevice"
        else
                # Single-disk SATA/NVMe/USB: resolve root by filesystem label
                local _rd
                _rd="$(/sbin/blkid -L SYNOROOT 2>/dev/null)"
                if [ -n "$_rd" ] && [ -b "$_rd" ]; then
                        echo "$_rd"
                else
                        echo "$RootRawDevice"
                fi
        fi
}
RootDevice="$(GetRootDevice)"
