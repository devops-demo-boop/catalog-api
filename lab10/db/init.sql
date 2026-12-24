-- Courts and weekly slots of the sports hall (demo data, no real people).
CREATE TABLE courts (id int PRIMARY KEY, name text NOT NULL);
CREATE TABLE slots (
  id serial PRIMARY KEY,
  court_id int NOT NULL REFERENCES courts (id),
  day text NOT NULL,
  starts text NOT NULL,
  booked boolean NOT NULL DEFAULT false,
  booked_by text
);
INSERT INTO courts VALUES (1, 'Court 1'), (2, 'Court 2'), (3, 'Court 3');
INSERT INTO slots (court_id, day, starts, booked, booked_by) VALUES
  (1, 'Mon', '18:00', true, 'member 1042'), (1, 'Mon', '19:00', false, NULL),
  (2, 'Mon', '18:00', false, NULL), (2, 'Mon', '19:00', true, 'member 2087'),
  (3, 'Tue', '17:00', false, NULL), (3, 'Tue', '18:00', false, NULL),
  (1, 'Wed', '18:00', true, 'member 1042'), (2, 'Wed', '19:00', false, NULL),
  (3, 'Thu', '18:00', false, NULL), (1, 'Fri', '17:00', false, NULL),
  (2, 'Fri', '18:00', true, 'member 3311'), (3, 'Sat', '10:00', false, NULL);
