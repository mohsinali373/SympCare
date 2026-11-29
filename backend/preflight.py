"""Bounded host checks. No proxy, firewall or system settings are modified."""
import argparse,importlib.util,json,socket,sys

def check_loopback(timeout=2):
    try:
        with socket.socket(socket.AF_INET,socket.SOCK_STREAM) as server:
            server.settimeout(timeout);server.bind(('127.0.0.1',0));server.listen(1)
            with socket.socket(socket.AF_INET,socket.SOCK_STREAM) as client:
                client.settimeout(timeout);client.connect(server.getsockname())
                peer,_=server.accept()
                with peer:
                    client.sendall(b'S');assert peer.recv(1)==b'S'
        return {'check':'loopback','ok':True,'detail':'Local TCP connect/accept succeeded'}
    except (OSError,AssertionError) as error:
        return {'check':'loopback','ok':False,'detail':f'{type(error).__name__}: {error}',
          'action':'Run in an environment that permits local loopback TCP. Python asyncio/TestClient requires it on this Windows runtime.'}

def check_dns(host):
    try:
        socket.getaddrinfo(host,443,type=socket.SOCK_STREAM)
        return {'check':host,'ok':True,'detail':'DNS resolution succeeded; download/TLS not yet verified'}
    except OSError as error:
        return {'check':host,'ok':False,'detail':f'{type(error).__name__}: {error}',
          'action':'This host must be reachable through authorized network access before Flutter dependencies can be downloaded.'}
def main():
    p=argparse.ArgumentParser();p.add_argument('--loopback',action='store_true');p.add_argument('--flutter-network',action='store_true');args=p.parse_args()
    checks=[]
    if args.loopback:checks.append(check_loopback())
    if args.flutter_network:checks.extend(check_dns(x) for x in ['storage.googleapis.com','pub.dev'])
    if not checks:p.error('Choose --loopback and/or --flutter-network')
    print(json.dumps({'checks':checks},indent=2))
    return 0 if all(c['ok'] for c in checks) else 1
if __name__=='__main__':sys.exit(main())
