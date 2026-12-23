#!/bin/sh
set -eu
psql -v ON_ERROR_STOP=1 --username postgres --dbname cookustom <<'SQL'
\getenv password APP_PASSWORD
CREATE ROLE cookustom LOGIN PASSWORD :'password';
ALTER DATABASE cookustom OWNER TO cookustom;
SQL
