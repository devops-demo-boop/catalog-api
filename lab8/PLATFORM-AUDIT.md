# Account of a login in the gate's log (platform team)

Our standard for sites that need the account of every login in their log.

- Add a log format called login and use it on every access_log line of the
  gate, instead of main.
- A login line starts like a main line: the real address, two dashes, the
  time, the request line in double quotes, the answer and the size of the
  answer, then the client's tool in double quotes. The main format comes
  with the nginx image, in its own /etc/nginx/nginx.conf.
- At the end it adds user= and the account from the user field of the login
  form, or a dash when a request has no account. Read the user field only:
  never the whole form, never the password field.
- nginx holds the body of a request in the variable request_body, and a map
  can pick one field out of it.
