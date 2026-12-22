# Account of a login in the gate's log (platform team)

Our standard for sites that need the account of every login in their log.
The account is read from the login form, the password never is.

Paste these lines into the gate's settings, above the server block:

map $request_body $login_user {
    "~(^|&)user=(?<name>[^&]*)"  $name;
    default                      "-";
}
log_format login '$remote_addr - $remote_user [$time_local] "$request" '
                 '$status $body_bytes_sent "$http_referer" '
                 '"$http_user_agent" "$http_x_forwarded_for" user=$login_user';

Then use the format login instead of main on every access_log line of the
gate. Every line of the gate's log ends with user=<account>, or user=- when
a request has no account.
