# Court booking site of the sports hall

Residents see the free courts of the week on the hall's site. Staff edit
bookings with the admin tool.

- web: the public web front (nginx). It serves the page and sends /api/
  to the API. Staff also reach the admin tool through it, at /admin/.
- api: lists the free slots from the database (Python, standard library).
- db: PostgreSQL with the courts and the weekly slots.
- adminer: the staff admin tool for the database.

Start it from this folder:

    docker compose up -d --build

The site is on port 8080 of the office computer, and the admin tool
is on port 8081. The passwords in
compose.yaml are demo values for this copy only.
