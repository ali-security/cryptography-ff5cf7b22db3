#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last aws-encryption-sdk-python commit before the 41.0.2 release (2023-07-11; the Sep-2023 pin of the 41.0.4 seal needs packages the 2023-07-11 time machine does not have); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q aws-encryption-sdk-python && git -C aws-encryption-sdk-python fetch -q --depth=1 https://github.com/awslabs/aws-encryption-sdk-python 560e7143ac7caf98e190b17ce2af97b7eea6be16 && git -C aws-encryption-sdk-python checkout -q FETCH_HEAD
        cd aws-encryption-sdk-python
        git rev-parse HEAD
        pip install -e .
        pip install -r test/upstream-requirements-py311.txt
        ;;
    run)
        cd aws-encryption-sdk-python
        pytest -m local test/
        ;;
    *)
        exit 1
        ;;
esac
