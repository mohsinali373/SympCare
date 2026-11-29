from unittest.mock import patch
from preflight import check_loopback,check_dns

def test_dns_failure_is_explicit():
    import socket
    with patch('preflight.socket.getaddrinfo',side_effect=socket.gaierror(11001,'blocked')):
        result=check_dns('storage.googleapis.com')
    assert result['ok'] is False and 'gaierror' in result['detail']
def test_loopback_failure_is_bounded_and_explicit():
    with patch('preflight.socket.socket',side_effect=PermissionError('blocked')):
        result=check_loopback()
    assert result['ok'] is False and 'PermissionError' in result['detail']
