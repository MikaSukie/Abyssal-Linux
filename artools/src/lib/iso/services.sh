#!/hint/bash
#
# SPDX-License-Identifier: GPL-3.0-or-later

#{{{ services

add_svc_openrc(){
    local mnt="$1" rlvl="${2:-default}"
    for svc in "${SERVICES[@]}"; do
        if [[ -f $mnt/etc/init.d/$svc ]];then
            msg2 "Setting %s: [%s]" "${INITSYS}" "$svc"
            chroot "$mnt" rc-update add "$svc" "$rlvl" &>/dev/null
        else
            warning "Service %s not found. Skipping." "$svc"
        fi
    done
}

add_user_svc_openrc(){
    local mnt="$1" rlvl="${2:-default}"
    for svc in "${USER_SERVICES[@]}"; do
        if [[ -f "$mnt"/etc/user/init.d/"$svc" ]];then
            msg2 "Setting user %s: [%s]" "${INITSYS}" "$svc"
            local rc=".config/rc/runlevels/default"
            chroot "$mnt" mkdir -p /home/"${LIVEUSER}/$rc"
            chroot "$mnt" ln -s /etc/user/init.d/"$svc" /home/"${LIVEUSER}/$rc/$svc"
            chroot "$mnt" chown -R "${LIVEUSER}:${LIVEUSER}" /home/"${LIVEUSER}"/.config/rc
        else
            warning "Service %s not found. Skipping." "$svc"
        fi
    done
}

#}}}