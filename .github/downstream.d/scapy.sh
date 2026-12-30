#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last scapy commit before 2023-09-19 (pin verified in the 41.0.4 seal, kept for 41.0.2); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q scapy && git -C scapy fetch -q --depth=1 https://github.com/secdev/scapy 219f2febd8456c440988b329b44c1dbcd0e47d0d && git -C scapy checkout -q FETCH_HEAD
        cd scapy
        git rev-parse HEAD
        pip install tox
        ;;
    run)
        cd scapy
        # this tox case uses sitepackages=true to use local cryptography
        tox -qe cryptography
        ;;
    *)
        exit 1
        ;;
esac
