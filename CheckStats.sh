#!/bin/bash
echo `date`
#cpu use threshold
cpu_threshold='80'
#mem idle threshold
total_mem=$(free -m | grep "Mem" | awk '{print $2}')
mem_threshold="$(echo "$total_mem*0.20" | bc | awk '{print int($1+0.5)}')"

 #disk use threshold
disk_threshold='80'
#---cpu
cpu_usage () {
cpu_idle=`top -b -n 1 | grep Cpu | awk '{print $8}'|cut -f 1 -d "."`
cpu_use=`expr 100 - $cpu_idle`
 echo "cpu utilization: $cpu_use"
if [ "$cpu_use" -gt "$cpu_threshold" ]
    then
        echo "cpu warning!!!"
        HOST_NAME=`hostname`
        HOST_IP=`hostname -I|sed 's/ *$//g'`
        TEXT="CPU Usage is $cpu_use on Server IP:$HOST_IP. Please check immediately."
        SUBJECT="AIRTEL-ZM-ZEDFIN-NEW:$HOST_NAME CPU Usage Warning"
        python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT" >> python.log
    else
        echo "cpu ok!!!"
fi
}
#---mem
mem_usage () {
 #MB units
mem_free=`free -m | grep "Mem" | awk '{print $4+$6}'`
 echo "memory space remaining : $mem_free MB"
if [ $mem_free -lt $mem_threshold  ]
    then
        echo "mem warning!!!"
        HOST_NAME=`hostname`
        HOST_IP=`hostname -I|sed 's/ *$//g'`
        TEXT="RAM Usage is above 80% on Server IP:$HOST_IP. Please check immediately."
        SUBJECT="AIRTEL-ZM-ZEDFIN-NEW:$HOST_NAME RAM Usage Warning"
        python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT"  >> python.log

    else
        echo "mem ok!!!"
fi
}
#---disk
disk_usage () {
disk_use=`df -P | grep /$ | grep -v -E '(tmp|boot)' | awk '{print $5}' | cut -f 1 -d "%"`
 echo "disk usage : $disk_use"
if [ $disk_use -gt $disk_threshold ]
    then
        echo "/ disk warning!!!"
        HOST_NAME=`hostname`
        HOST_IP=`hostname -I|sed 's/ *$//g'`
        TEXT="Disk Usage of / is $disk_use on Server IP:$HOST_IP. Please check immediately."
        SUBJECT="AIRTEL-ZM-ZEDFIN-NEW:$HOST_NAME Disk Usage Warning"
        python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT"  >> python.log
    else
        echo "/dev/root disk ok!!!"
fi
disk_use=`df -P | grep /home | grep -v -E '(tmp|boot)' | awk '{print $5}' | cut -f 1 -d "%"`
 echo "disk usage : $disk_use"
if [ $disk_use -gt $disk_threshold ]
    then
        echo "/yabx-storage disk warning!!!"
        HOST_NAME=`hostname`
        HOST_IP=`hostname -I|sed 's/ *$//g'`
        TEXT="Disk Usage of /home is $disk_use on Server IP:$HOST_IP. Please check immediately."
        SUBJECT="AIRTEL-ZM-ZEDFIN-NEW:$HOST_NAME Disk Usage Warning"
        python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT"  >> python.log
    else
        echo "/home disk ok!!!"
fi


}
cpu_usage
mem_usage
disk_usage