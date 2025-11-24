#!/usr/bin/env python
# Python WebSocket SSH Proxy (Standard Replacement)

import socket, threading, thread, select, signal, sys, time, getopt

# Configuration
LISTENING_ADDR = '0.0.0.0'
LISTENING_PORT = 80  # Default port, can be changed via args

# Passwords/Key logic can be added here if needed, 
# but usually for VPN injection we just need a raw tunnel.

def main():
    try:
        opts, args = getopt.getopt(sys.argv[1:], "l:p:b:", ["listen=", "port=", "buffer="])
    except getopt.GetoptError as err:
        print str(err)
        sys.exit(2)
    
    listen_port = LISTENING_PORT
    buffer_size = 4096
    
    for o, a in opts:
        if o in ("-p", "--port"):
            listen_port = int(a)
        elif o in ("-b", "--buffer"):
            buffer_size = int(a)

    try:
        server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        server.bind((LISTENING_ADDR, listen_port))
        server.listen(200)
        print "[*] Listening on port %d" % listen_port
        
        while True:
            try:
                client, addr = server.accept()
                threading.Thread(target=client_handler, args=(client, buffer_size)).start()
            except Exception as e:
                print "[!] Error accepting connection: " + str(e)
                
    except KeyboardInterrupt:
        print "\n[*] Stopping..."
        server.close()
        sys.exit()

def client_handler(client, buffer_size):
    # Simple HTTP Handshake handling for Injection
    try:
        request = client.recv(buffer_size)
        
        # Here we determine if it's a WS upgrade request or direct SSH
        # For simplicity in this replacement, we assume direct forwarding to SSH (Port 22)
        # You might need to parse the 'Host' header if you route to different ports.
        
        target_host = '127.0.0.1'
        target_port = 22 # SSH Port

        target = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        target.connect((target_host, target_port))

        # Return 200 OK or 101 Switching Protocols based on your App needs
        # Most injectors expect a 200 OK response after sending the payload
        client.send("HTTP/1.1 200 OK\r\n\r\n")
        
        # Start Tunneling
        proxy_handler(client, target, buffer_size)
        
    except Exception as e:
        try: client.close()
        except: pass
        try: target.close()
        except: pass

def proxy_handler(client, target, buffer_size):
    sockets = [client, target]
    while True:
        r, w, x = select.select(sockets, [], [])
        if client in r:
            data = client.recv(buffer_size)
            if not data: break
            target.send(data)
        if target in r:
            data = target.recv(buffer_size)
            if not data: break
            client.send(data)
    client.close()
    target.close()

if __name__ == '__main__':
    main()
