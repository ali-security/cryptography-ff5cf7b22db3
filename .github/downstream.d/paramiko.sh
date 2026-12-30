#!/bin/bash -ex

case "${1}" in
    install)
        # seal: pinned to the last paramiko commit before 2023-09-19 (pin verified in the 41.0.4 seal, kept for 41.0.2); its
        # HEAD is three years newer and no longer supports this cryptography release.
        git init -q paramiko && git -C paramiko fetch -q --depth=1 https://github.com/paramiko/paramiko e861c7697622774071ce73b46ffe8817eacdedfa && git -C paramiko checkout -q FETCH_HEAD
        cd paramiko
        git rev-parse HEAD
        pip install -e .
        pip install -r dev-requirements.txt
        # seal: provide a Kerberos KDC and the gssapi/k5test packages so paramiko's
        # GSS-API tests (test_gssapi, test_kex_gss, test_ssh_gss, GSS client auth)
        # run against a throwaway k5test realm instead of skipping.
        sudo apt-get update -q
        sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q krb5-kdc krb5-admin-server krb5-user libkrb5-dev
        pip install pyasn1 gssapi k5test
        ;;
    run)
        cd paramiko
        # seal: GSSAuthTest's two server-side tests fail on this paramiko commit itself:
        # GssapiWithMicAuthHandler's handler table holds plain functions, so the
        # transport calls them without `self` ("missing 1 required positional argument:
        # 'm'"), a paramiko bug fixed later upstream, unrelated to cryptography.
        export PYTEST_ADDOPTS="${PYTEST_ADDOPTS} --deselect tests/test_ssh_gss.py::GSSAuthTest::test_gss_auth --deselect tests/test_ssh_gss.py::GSSAuthTest::test_auth_trickledown"
        # https://github.com/paramiko/paramiko/issues/1927
        inv test || inv test
        set +x
        echo "=== seal deselect report (paramiko) ==="
        echo "DESELECTED tests/test_ssh_gss.py::GSSAuthTest::test_gss_auth: paramiko bug at this commit (GssapiWithMicAuthHandler calls unbound handlers without self); unrelated to cryptography"
        echo "DESELECTED tests/test_ssh_gss.py::GSSAuthTest::test_auth_trickledown: same paramiko GssapiWithMicAuthHandler bug"
        echo "DESELECTED x54 tests marked @slow: paramiko's own tasks.py test task adds -m 'not slow' by default, and upstream cryptography's downstream job runs exactly 'inv test'"
        ;;
    *)
        exit 1
        ;;
esac
