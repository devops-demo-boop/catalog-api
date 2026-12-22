#!/bin/sh
# Security team (Ines): what the gate sends to staff machines, one staff login
# with tonight's revocation list, the watcher's count of staff connections
# since the last check, and where site keys sit in the project folder.
# Run from the project folder: sh checks/keycheck.sh

P="$(basename "$(pwd)")"   # stack name = project folder name
NS=nicolaka/netshoot:v0.13
LEAKED=f8af9b69211ddb2496f91f0b275aaacb2e0e5c172ee93074ed678ebf1138fb4e
GET_CERTS='openssl s_client -connect 10.40.1.10:443 -servername portal.site.test -showcerts </dev/null 2>/dev/null |
  awk "/BEGIN CERT/{n++; f=\"/tmp/c\" n} f{print > f} /END CERT/{f=\"\"}"'

# 1. The certificates the gate sends, as any staff machine receives them.
docker run --rm --network "$P"_site --ip 10.40.1.22 $NS sh -c "$GET_CERTS"'
  echo "certificates the gate sends: $(ls /tmp/c* 2>/dev/null | wc -l)"
  for f in $(ls /tmp/c* 2>/dev/null); do
    cn() { openssl x509 -in $f -noout -$1 -nameopt multiline | sed -n "s/ *commonName *= //p"; }
    ser=$(openssl x509 -in $f -noout -serial | cut -d= -f2 | cut -c1-8)
    echo "  $(cn subject), serial $ser..., issued by $(cn issuer)"
  done'

# 2. One staff login, from a machine with tonight's revocation list.
r=$(docker run --rm --network "$P"_site --ip 10.40.1.20 -v "$(pwd)/certs:/certs:ro" $NS \
  curl -s -o /dev/null -w "%{http_code} %{ssl_verify_result}" --max-time 5 \
  --cacert /certs/site-ca.crt --crlfile /certs/site.crl \
  --resolve portal.site.test:443:10.40.1.10 \
  -d "user=minh&password=Copper-Meadow-41" https://portal.site.test/login)
case $r in
  "200 "*) say="login ok" ;;
  *" 23")  say="refused by the staff machine: certificate revoked" ;;
  *" 20")  say="refused by the staff machine: unable to get local issuer certificate" ;;
  "000 "*) say="no answer" ;;
  *)       say="login refused (${r% *})" ;;
esac
echo "staff 10.40.1.20 with tonight's revocation list: $say"

# 3. The watcher: a TLS handshake about every 0.05 s, checked like a staff machine.
if [ "$(docker inspect -f '{{.State.Running}}' "$P"-watch 2>/dev/null)" = "true" ]; then
  set -- $(docker exec "$P"-watch sh -c 'cat /tmp/n; echo "0 0 0" > /tmp/n')
  echo "staff connections since the last check: $1 ok, $2 refused, $3 no answer"
else
  docker rm -f "$P"-watch >/dev/null 2>&1
  docker run -d --name "$P"-watch --network "$P"_site --ip 10.40.1.21 \
    -v "$(pwd)/certs:/certs:ro" $NS timeout 3600 sh -c '
    echo "0 0 0" > /tmp/n; last=""
    while true; do
      cat /certs/site-ca.crt /certs/site.crl > /tmp/trust
      out=$(timeout 3 openssl s_client -connect 10.40.1.10:443 \
        -servername portal.site.test -CAfile /tmp/trust -crl_check \
        -verify_return_error </dev/null 2>&1)
      why=$(echo "$out" | sed -n "s/.*verify error:num=[0-9]*://p" | head -1)
      if echo "$out" | grep -q "^subject=" &&
         echo "$out" | grep -q "Verify return code: 0 (ok)"; then s="ok"
      elif [ -n "$why" ]; then s="refused, $why"
      else s="no answer"; fi
      read a b c < /tmp/n
      case $s in ok) a=$((a+1)) ;; refused*) b=$((b+1)) ;; *) c=$((c+1)) ;; esac
      echo "$a $b $c" > /tmp/n
      if [ "$s" != "$last" ]; then echo "$(date +%H:%M:%S) staff connections: $s"; last=$s; fi
      sleep 0.05
    done' >/dev/null
  echo "staff connections since the last check: watcher started now"
fi

# 4. Site keys in the project folder: the leaked one, and the one in use.
docker run --rm --network "$P"_site --ip 10.40.1.22 -v "$(pwd):/p:ro" $NS sh -c "$GET_CERTS"'
  pub() { openssl pkey "$@" -outform DER 2>/dev/null | sha256sum | cut -c1-64; }
  served=$(openssl x509 -in /tmp/c1 -pubkey -noout 2>/dev/null | pub -pubin)
  cd /p; leaked=""; inuse=""
  for k in $(find . -name "*.key" | sort); do
    h=$(pub -in $k -pubout); k=${k#./}
    [ "$h" = "'$LEAKED'" ] && leaked="$leaked $k"
    [ "$h" = "$served" ] && inuse="$inuse $k"
  done
  echo "leaked key in the project folder:${leaked:- none}"
  echo "key of the certificate the gate sends, in the project folder:${inuse:- none}"'
