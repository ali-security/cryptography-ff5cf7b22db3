#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last twisted commit before 2023-09-19 (pin verified in the 41.0.4 seal, kept for 41.0.2); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q twisted && git -C twisted fetch -q --depth=1 https://github.com/twisted/twisted 03073d144d7c7770248c429fa36e7383222aadbf && git -C twisted checkout -q FETCH_HEAD
        cd twisted
        git rev-parse HEAD
        pip install ".[all_non_platform]"
        # seal: provide the optional test dependencies twisted's suite looks for, so
        # those tests run instead of skipping: subunit for SubunitReporterTests, and the
        # MySQL/PostgreSQL drivers for test_adbapi (servers are started in `run`).
        sudo apt-get update -q
        sudo apt-get install -y -q libmysqlclient-dev pkg-config
        pip install python-subunit mysqlclient "psycopg[binary]"
        # seal: PyGObject (twisted's gtk_platform extra, its tox `gtk` env) + GTK 3
        # typelibs + Xvfb for the gireactor tests, and all locales for the
        # es_AR.UTF-8 conch cftp listing tests.
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libgirepository1.0-dev libcairo2-dev gir1.2-gtk-3.0 xvfb locales-all
        pip install PyGObject
        ;;
    run)
        cd twisted
        # seal: twisted's tox sets TOX_INI_DIR so names/test_examples can find
        # docs/names/examples; without it those 12 tests skip.
        export TOX_INI_DIR="$PWD"
        # seal: keep a copy of the output for the per-reason skip summary printed last.
        set -o pipefail
        # seal: xvfb-run provides the X display the Gtk-based gireactor tests need.
        xvfb-run -a python -m twisted.trial -j4 src/twisted 2>&1 | tee /tmp/seal-trial.log
        # seal: test_adbapi's MySQL/Psycopg classes share one `simple` table in one
        # database, so under -j4 they collide ("Table 'simple' already exists"). Start
        # the runner's preinstalled MySQL + PostgreSQL (stopped by default) with the
        # twisted_test db/user test_adbapi expects, and run test_adbapi serially.
        sudo systemctl start mysql.service
        sudo mysql -uroot -proot -e "CREATE DATABASE twisted_test; CREATE USER 'twisted_test'@'localhost' IDENTIFIED BY 'twisted_test'; GRANT ALL PRIVILEGES ON twisted_test.* TO 'twisted_test'@'localhost'; FLUSH PRIVILEGES;"
        # psycopg connects over the local socket, where Ubuntu's default peer auth
        # rejects the twisted_test role; switch local socket auth to password (scram).
        sudo sed -i -E 's/^(local[[:space:]]+all[[:space:]]+all[[:space:]]+)peer/\1scram-sha-256/' /etc/postgresql/*/main/pg_hba.conf
        sudo systemctl start postgresql.service
        sudo -u postgres psql -c "CREATE USER twisted_test WITH PASSWORD 'twisted_test';"
        sudo -u postgres createdb -O twisted_test twisted_test
        # psycopg-binary bundles its own libpq, whose default socket dir is /tmp rather
        # than Ubuntu's /var/run/postgresql; connect over TCP (password auth) instead,
        # and fail loudly here if either database is not reachable.
        export PGHOST=localhost
        python -c "import psycopg; psycopg.connect(dbname='twisted_test', user='twisted_test', password='twisted_test').close(); print('seal: PostgreSQL reachable')"
        # twisted's PsycopgConnector (this commit) passes psycopg2-style `database=` to
        # psycopg 3, which rejects it, so its Psycopg* tests skip whatever server is up.
        python -c "
import psycopg
try:
    psycopg.connect(database='twisted_test', user='twisted_test', password='twisted_test').close()
    print('seal: twisted PsycopgConnector call accepted')
except psycopg.ProgrammingError as e:
    print('seal: twisted PsycopgConnector call rejected by psycopg', psycopg.__version__, '->', e)
"
        python -c "import MySQLdb; MySQLdb.connect(db='twisted_test', user='twisted_test', passwd='twisted_test').close(); print('seal: MySQL reachable')"
        python -m twisted.trial twisted.test.test_adbapi
        set +x
        echo "=== seal skip report (twisted): skips with no installable provider on Python 3 ==="
        echo "NOTE the MySQL* test_adbapi tests skip in the -j4 run (no db yet) and run in the serial test_adbapi run that follows it"
        echo "SKIP twisted.test.test_adbapi Psycopg*: twisted bug at this commit, its PsycopgConnector passes database= which psycopg 3 rejects (invalid connection option, shown above) although PostgreSQL is up and reachable"
        echo "SKIP twisted.test.test_adbapi Firebird*: kinterbasdb is a Python-2-only driver (no Python 3 release), so the Firebird connector cannot load"
        echo "SKIP twisted.test.test_adbapi PyPgSQL*: pyPgSQL is a Python-2-only driver (last release 2006), so the PyPgSQL connector cannot load"
        echo "SKIP twisted.test.test_adbapi pysqlite2*: pysqlite2 is the Python-2-only predecessor of the stdlib sqlite3 module; the SQLite3 connector tests run instead"
        echo "SKIP twisted.web.test.test_soap SOAPTests: SOAPpy is Python-2-only (last release 2011) and cannot be installed on Python 3"
        echo "SKIP Windows/macOS/kqueue/IOCP/gi/Tkinter/root-only tests: platform guards in twisted's own source (this leg is Linux, non-root, headless)"
        echo "=== seal skip summary (twisted -j4 run): one line per skip reason, with count and one example test ==="
        python - /tmp/seal-trial.log <<'PY'
import collections, sys
lines = open(sys.argv[1], encoding="utf-8", errors="replace").read().splitlines()
counts, example, i = collections.Counter(), {}, 0
while i < len(lines):
    if lines[i].strip() == "[SKIPPED]":
        i += 1
        reason = []
        while i < len(lines) and lines[i].strip():
            reason.append(lines[i].strip()); i += 1
        tests = []
        while i < len(lines) and not lines[i].startswith(("=====", "-----")):
            if lines[i].strip():
                tests.append(lines[i].strip())
            i += 1
        key = " ".join(reason)[:150] or "(no reason text)"
        counts[key] += len(tests)
        example.setdefault(key, tests[0] if tests else "")
    else:
        i += 1
for key, n in counts.most_common():
    print(f"SKIP x{n} {key} [e.g. {example[key]}]")
print(f"seal: {sum(counts.values())} skipped tests across {len(counts)} reasons")
PY
        ;;
    *)
        exit 1
        ;;
esac
