#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last pyopenssl commit before 2023-09-19 (pin verified in the 41.0.4 seal, kept for 41.0.2); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q pyopenssl && git -C pyopenssl fetch -q --depth=1 https://github.com/pyca/pyopenssl dca21f23b519b5755470bf00f9cfab09c6acde0b && git -C pyopenssl checkout -q FETCH_HEAD
        cd pyopenssl
        git rev-parse HEAD
        pip install -e ".[test]"
        ;;
    run)
        cd pyopenssl
        pytest tests
        ;;
    *)
        exit 1
        ;;
esac
