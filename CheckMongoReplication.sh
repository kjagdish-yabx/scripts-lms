#!/bin/bash
# MongoDB host and port
MONGO_HOST="127.0.0.1"
MONGO_PORT="27077"
MONGO_USER="yabx-zedfin-mongo"
MONGO_PASSWD="kVu0mX7KP7pO0aBn"
 
# Path to the email Python script
EMAIL_SCRIPT="/home/yabx/scripts/send_email.py"
 
# Subject and receiver details
EMAIL_SUBJECT="AIRTEL-ZM-ZEDFIN MongoDB Replication Alert"
 
# Get replica set status
REPLICA_STATUS=$(mongosh --quiet --host "$MONGO_HOST" --port "$MONGO_PORT" -u "$MONGO_USER" -p "$MONGO_PASSWD" --eval "rs.status()")
 
if [ $? -ne 0 ]; then
    ERROR_MSG="Unable to connect to MongoDB at $MONGO_HOST:$MONGO_PORT"
    python "$EMAIL_SCRIPT" "$EMAIL_SUBJECT" "$ERROR_MSG" "$EMAIL_RECEIVERS"
    exit 1
fi
 
# Check if any member is not PRIMARY or SECONDARY
NOT_OK=$(echo "$REPLICA_STATUS" | grep -v '"stateStr" : "PRIMARY"' | grep -v '"stateStr" : "SECONDARY"' | grep '"stateStr"')
 
if [ -n "$NOT_OK" ]; then
    MSG="MongoDB replication issue detected on $(hostname).\n\n$NOT_OK\n\nFull Status:\n$REPLICA_STATUS"
    python "$EMAIL_SCRIPT" "$EMAIL_SUBJECT" "$MSG" "$EMAIL_RECEIVERS"
    exit 2
else
    echo "MongoDB replication is healthy."
    exit 0
fi