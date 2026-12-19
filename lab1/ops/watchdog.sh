#!/bin/sh
# Site ops: restarts the api when the back office stops answering.
# Every EVERY seconds it checks PROBE_URL (http://... or tcp://host:port);
# after FAILS failed checks in a row it restarts the TARGET container.
EVERY=${EVERY:-5}
FAILS=${FAILS:-3}
probe() {
  case "$PROBE_URL" in
    tcp://*) hp=${PROBE_URL#tcp://}; nc -z -w 3 "${hp%:*}" "${hp##*:}" ;;
    *) wget -q -T 3 -O /dev/null "$PROBE_URL" ;;
  esac
}
fails=0
echo "watchdog: checking $PROBE_URL every ${EVERY}s, restarts $TARGET after $FAILS failed checks"
while true; do
  if probe >/dev/null 2>&1; then
    fails=0
  else
    fails=$((fails + 1))
    echo "watchdog: health check failed ($fails of $FAILS)"
    if [ "$fails" -ge "$FAILS" ]; then
      if out=$(docker restart -t 5 "$TARGET" 2>&1); then
        echo "watchdog: restarted $TARGET"
      else
        echo "watchdog: restart of $TARGET FAILED: $(echo "$out" | tr '\n' ' ' | cut -c1-90)"
      fi
      fails=0
    fi
  fi
  sleep "$EVERY"
done
