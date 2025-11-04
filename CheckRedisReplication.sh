#!/bin/bash

# Configuration thresholds
WARNING_LAG_BYTES=10000
CRITICAL_LAG_BYTES=100000
WARNING_LAG_SECONDS=5
CRITICAL_LAG_SECONDS=10


# Get replication info from Redis
REPL_INFO=$(redis-cli -p 6300 -a 'dxkQx1Mqfw5FUzUMrIf4' INFO replication 2>/dev/null)

# Extract master offset
MASTER_OFFSET=$(echo "$REPL_INFO" | grep '^master_repl_offset:' | cut -d':' -f2 | tr -d '\r')

# Debug output for master offset
echo "Master Offset      : $MASTER_OFFSET"

# Check if master offset is valid
if ! [[ "$MASTER_OFFSET" =~ ^[0-9]+$ ]]; then
    echo "ERROR: Master offset is invalid or empty."
    exit 3
fi

# Initialize arrays for slave offsets and lags
declare -a SLAVE_OFFSETS
declare -a SLAVE_LAGS
declare -a SLAVE_BYTE_LAGS
declare -i CRITICAL_COUNT=0
declare -i WARNING_COUNT=0
declare -a CRITICAL_SLAVES
declare -a WARNING_SLAVES

# Extract slave information (assuming slaves are listed as slave0, slave1, etc.)
SLAVE_LINES=$(echo "$REPL_INFO" | grep '^slave[0-9]\+:' | tr -d '\r')

# Check if any slaves are present
if [[ -z "$SLAVE_LINES" ]]; then
    echo "ERROR: No slaves found."
    exit 3
fi

# Process each slave
INDEX=0
while IFS= read -r line; do
    SLAVE_OFFSET=$(echo "$line" | grep -oP 'offset=\K[0-9]+')
    SLAVE_LAG=$(echo "$line" | grep -oP 'lag=\K[0-9]+')

    # Debug output for each slave
    echo -e "Slave $INDEX Lag (secs): \e[32m$SLAVE_LAG\e[0m"

    # Validate slave offset and lag
    if ! [[ "$SLAVE_OFFSET" =~ ^[0-9]+$ ]] || ! [[ "$SLAVE_LAG" =~ ^[0-9]+$ ]]; then
        echo "ERROR: Invalid offset or lag for slave $INDEX."
        exit 3
    fi

    # Calculate byte lag for this slave
    BYTE_LAG=$((MASTER_OFFSET - SLAVE_OFFSET))
    SLAVE_OFFSETS[$INDEX]=$SLAVE_OFFSET
    SLAVE_LAGS[$INDEX]=$SLAVE_LAG
    SLAVE_BYTE_LAGS[$INDEX]=$BYTE_LAG

    echo -e "SLAVE_BYTE_LAG[$INDEX]: \e[31m$BYTE_LAG\e[0m"

    # Check alert conditions
    if [[ "$BYTE_LAG" -gt "$CRITICAL_LAG_BYTES" || "$SLAVE_LAG" -gt "$CRITICAL_LAG_SECONDS" ]]; then
        CRITICAL_COUNT+=1
        CRITICAL_SLAVES+=("Slave $INDEX (Offset: $SLAVE_OFFSET, Byte Lag: $BYTE_LAG, Lag Seconds: $SLAVE_LAG)")
    elif [[ "$BYTE_LAG" -gt "$WARNING_LAG_BYTES" || "$SLAVE_LAG" -gt "$WARNING_LAG_SECONDS" ]]; then
        WARNING_COUNT+=1
        WARNING_SLAVES+=("Slave $INDEX (Offset: $SLAVE_OFFSET, Byte Lag: $BYTE_LAG, Lag Seconds: $SLAVE_LAG)")
    fi

    ((INDEX++))
done <<< "$SLAVE_LINES"

# Alert logic
HOST_NAME=$(hostname)
HOST_IP=$(hostname -I | sed 's/ *$//g')

if [[ "$CRITICAL_COUNT" -gt 0 ]]; then
    echo "CRITICAL: $CRITICAL_COUNT replica(s) significantly behind."
    SUBJECT="REDIS REPLICA CRITICAL ALERT - $HOST_IP"
    TEXT="CRITICAL ALERT: Redis replica(s) significantly behind on server $HOST_NAME ($HOST_IP).\n"
    TEXT+="Master Offset: $MASTER_OFFSET\n"
    TEXT+="Critical Slaves:\n"
    for SLAVE in "${CRITICAL_SLAVES[@]}"; do
        TEXT+="$SLAVE\n"
    done
    if [[ "$WARNING_COUNT" -gt 0 ]]; then
        TEXT+="\nWarning Slaves:\n"
        for SLAVE in "${WARNING_SLAVES[@]}"; do
            TEXT+="$SLAVE\n"
        done
    fi
    TEXT+="Please investigate immediately."

    python3 /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT" >> python.log
    exit 2

elif [[ "$WARNING_COUNT" -gt 0 ]]; then
    echo "WARNING: $WARNING_COUNT replica(s) slightly lagging."
    SUBJECT="REDIS REPLICA WARNING - $HOST_NAME"
    TEXT="WARNING: Redis replica lag detected on server $HOST_NAME ($HOST_IP).\n"
    TEXT+="Master Offset: $MASTER_OFFSET\n"
    TEXT+="Lagging Slaves:\n"
    for SLAVE in "${WARNING_SLAVES[@]}"; do
        TEXT+="$SLAVE\n"
    done
    TEXT+="Please review and take necessary action."

    python3 /home/yabx/scripts/send_mail.py "$SUBJECT" "$TEXT" >> python.log
    exit 1

else
    echo -e "\e[32mOK: All replicas are in sync.\e[0m"
    exit 0
fi
 

