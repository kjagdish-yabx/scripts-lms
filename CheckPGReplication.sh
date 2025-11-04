#!/bin/bash
echo `date` >> PGMaster-slavelog.txt
leg_threshold=300000
PG_USER=pgg_superadmins
PG_PASSWD=
DATABASE=zedfin_production

psql -U $PG_USER -d $DATABASE -c  "SELECT  pg_is_in_recovery() AS is_slave, pg_last_wal_receive_lsn() AS receive, pg_last_wal_replay_lsn() AS replay, pg_last_wal_receive_lsn() = pg_last_wal_replay_lsn() AS synced, (   EXTRACT(EPOCH FROM now()) -EXTRACT(EPOCH FROM pg_last_xact_replay_timestamp())) ::int AS lag;" >> PGMaster-slavelog.txt
psql -U $PG_USER -d $DATABASE -c "SELECT  EXTRACT(EPOCH FROM now()) -EXTRACT(EPOCH FROM pg_last_xact_replay_timestamp())" > leg.txt
leg=`sed -n 3p log.txt`
awk -v v="$leg" 'BEGIN{printf "%d", v}'
echo "$v"
if [[ "$v" > "$leg_threshold" ]]
then
    echo "Warning!!! Postgres Slave is not synced with Master"
    HOST_NAME=`hostname`
    HOST_IP=`hostname -I|sed 's/ *$//g'`
    TEXT="POSTGRES Replication is not synced on Server IP:$HOST_IP. Please check immediately."
    SUBJECT="AIRTEL-ZM-ZEDFIN:$HOST_NAME POSTGRES Replication Warning"
    python /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT" >> python.log
else
    echo "Postgres is Synced with Master!!!"
fi
