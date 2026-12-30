#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last josepy commit before the 41.0.2 release (2023-07-11); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q josepy && git -C josepy fetch -q --depth=1 https://github.com/certbot/josepy 79acf2fdd15be409652d4ae31bbd16c36c7d843a && git -C josepy checkout -q FETCH_HEAD
        cd josepy
        git rev-parse HEAD
        # seal: the installer now installs Poetry 2.x, which fails here and dropped `poetry export`;
        # pin the Poetry release current on the 41.0.2 release day (2023-07-11; 1.6.x postdates the time machine).
        curl -sSL https://install.python-poetry.org | python3 - --version 1.5.1
        "${HOME}/.local/bin/poetry" export -f constraints.txt --dev --without-hashes -o constraints.txt
        pip install -e . pytest -c constraints.txt
        ;;
    run)
        cd josepy
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
