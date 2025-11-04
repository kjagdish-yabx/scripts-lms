#!/bin/bash
#cd /yabx-storage/yabx


if [ "$1" = "" -o "$2" = "" ];
then
        echo applicaiton name for monitoring is missing, Please specify in given format [./CheckAppStatus.sh service_grep_string application_name receiver_mail_id\(optional\)]
else
        VAR=""
        APP=`ps -aef | grep $1 |egrep -v "grep|CheckAppStatus.sh"`
        if [ "$APP" != "$VAR" ]
        then
                echo $(date) $2 Running .....................
        else
                echo $(date) $2 is not running.....................
           HOST_NAME=`hostname`
           HOST_IP=`hostname -I|sed 's/ *$//g'`
           TEXT="$2 service is down on Server IP:$HOST_IP. Please check immediately."
           SUBJECT="AIRTEL-ZM-ZEDFIN-NEW:$HOST_NAME $2 service down"
           python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT" $3 >> python.log
        fi
fi