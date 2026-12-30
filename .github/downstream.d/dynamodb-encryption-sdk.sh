#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last aws-dynamodb-encryption-python commit before the 41.0.2 release (2023-07-11; the Sep-2023 pin of the 41.0.4 seal needs packages the 2023-07-11 time machine does not have); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q aws-dynamodb-encryption-python && git -C aws-dynamodb-encryption-python fetch -q --depth=1 https://github.com/awslabs/aws-dynamodb-encryption-python e6bb11e5a2aa43fdd04a018f6ecb9bed28eaeec5 && git -C aws-dynamodb-encryption-python checkout -q FETCH_HEAD
        cd aws-dynamodb-encryption-python
        git rev-parse HEAD
        pip install -e .
        pip install -r test/upstream-requirements-py311.txt
        ;;
    run)
        cd aws-dynamodb-encryption-python
        pytest -n auto test/ -m "local and not slow and not veryslow and not nope"
        ;;
    *)
        exit 1
        ;;
esac
