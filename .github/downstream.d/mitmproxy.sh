#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last mitmproxy commit before the 41.0.2 release (2023-07-11; the Sep-2023 pin of the 41.0.4 seal needs packages the 2023-07-11 time machine does not have); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q mitmproxy && git -C mitmproxy fetch -q --depth=1 https://github.com/mitmproxy/mitmproxy 1cb0cb1afdaaf006529beea5301362696530cd5f && git -C mitmproxy checkout -q FETCH_HEAD
        cd mitmproxy
        git rev-parse HEAD
        pip install -e ".[dev]"
        ;;
    run)
        cd mitmproxy
        pytest test
        ;;
    *)
        exit 1
        ;;
esac
