# go-nats
Hello world for NATS.  

## Basic tests

### Run NATS from docker
```sh
docker run -d --name nats -p 4222:4222 -p 8222:8222 nats:latest
```

```sh
docker run -d --name nats-alpine -p 4222:4222 nats:alpine
docker exec -it nats /bin/sh
```

### Subscriber Terminal
```sh
nats sub hello.subject
```

```sh
nats --server=127.0.0.1 sub gutentag.subject
```

## Publisher Terminal
```sh
nats pub hello.subject "Hello local NATS!"
```

```sh
nats --server=127.0.0.1 pub gutentag.subject "Gutag Tag!"
```

## Authentication

### User and Password

nats.conf  
```json
authorization {
  users: [
    { user: order-svc, password: s3cr3t }
    { user: analytics-reader, password: an4lytics }
    { nkey: Uxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx }
  ]
}
```
**nkey** to be added after `nats auth nkey show ...` , see **Nkey** section below.  

```sh
docker run -d \
  --name nats-alpine \
  -p 4222:4222 \
  -p 8222:8222 \
  -v $(pwd)/nats.conf:/etc/nats/nats.conf \
  nats:alpine \
  -c /etc/nats/nats.conf
```

```sh
nats sub orders.created \
  --user order-svc \
  --password "s3cr3t"
```

```sh
nats pub orders.created \
  --user order-svc \
  --password "s3cr3t" \
  '{"order_id":"ord_8w2k","customer":"acme-co","total_cents":4200,"ts":"2026-05-22T10:14:22Z"}'
```

### Nkey

Generate the keypair. The private seed goes to user.nk and nothing
is printed; `show` prints the matching public key for the config.
```sh
nats auth nkey gen user --output user.nk
nats auth nkey show user.nk
Uxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

Put that public key in the server's user list:
authorization { users: [ { nkey: Uxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx } ] }

Connect with the seed file. The client signs the server's nonce with
the seed, so the secret never crosses the wire. A seed the server
doesn't know fails with: nats: error: nats: Authorization Violation

Subscribes:  
```sh
nats sub orders.created --nkey user.nk
```

Publishes:  
```sh
nats pub orders.created \
  --nkey user.nk \
  '{"order_id":"ord_9w2k","customer":"acme-nk","total_cents":4200,"ts":"2026-05-22T10:14:22Z"}'
# Expected output:
# 18:02:29 Published 91 bytes to "orders.created"
```

## System misc

### show open ports
```sh
[sudo] ss -tulnp
```

```sh
ubuntu@ubuntu-ideapad:~/go/github.com/seblkma/go-nats$ ss -tulnp
Netid   State     Recv-Q    Send-Q       Local Address:Port        Peer Address:Port   Process                             
udp     UNCONN    0         0            127.0.0.53%lo:53               0.0.0.0:*                                          
udp     UNCONN    0         0                  0.0.0.0:5353             0.0.0.0:*                                          
udp     UNCONN    0         0                  0.0.0.0:47969            0.0.0.0:*                                          
udp     UNCONN    0         0                     [::]:5353                [::]:*                                          
udp     UNCONN    0         0                     [::]:42586               [::]:*                                          
tcp     LISTEN    0         511              127.0.0.1:42321            0.0.0.0:*       users:(("code",pid=7665,fd=43))    
tcp     LISTEN    0         511              127.0.0.1:42469            0.0.0.0:*       users:(("code",pid=11728,fd=50))   
tcp     LISTEN    0         128              127.0.0.1:631              0.0.0.0:*                                          
tcp     LISTEN    0         4096         127.0.0.53%lo:53               0.0.0.0:*                                          
tcp     LISTEN    0         4096               0.0.0.0:8222             0.0.0.0:*                                          
tcp     LISTEN    0         4096               0.0.0.0:4222             0.0.0.0:*                                          
tcp     LISTEN    0         128                  [::1]:631                 [::]:*                                          
tcp     LISTEN    0         4096                  [::]:8222                [::]:*                                          
tcp     LISTEN    0         4096                  [::]:4222                [::]:* 
```

### watch connections

```sh
nc localhost 4222
```

```sh
ubuntu@ubuntu-ideapad:~/go/github.com/seblkma/go-nats$ nc localhost 4222
INFO {"server_id":"ND3JCLWB6NSGSSKHWQCKI5E3TWXWP3CCP43KJ4TCZ75ULK7CQ4ZY3FMC","server_name":"ND3JCLWB6NSGSSKHWQCKI5E3TWXWP3CCP43KJ4TCZ75ULK7CQ4ZY3FMC","version":"2.15.4","proto":1,"git_commit":"0045630","go":"go1.27.5","host":"0.0.0.0","port":4222,"headers":true,"auth_required":true,"max_payload":1048576,"client_id":5,"client_ip":"172.17.0.1","nonce":"SmA5Er1XJWXHyVQ","cluster":"my_cluster","api_lvl":5,"xkey":"XB2ATB7LO7VH72J3EEX7OWM46FKS6UKB6GDZZZOJTINY27XSSR7XKADH"} 
-ERR 'Authentication Timeout'
```

### Server info

Client can check its account info: 
```sh
ubuntu@ubuntu-ideapad:~/go/github.com/seblkma/go-nats$ nats account info --nkey user.nk
Account Information

                      User: UC2HZ3ROBRCH6QZ6PVXHA22SOR23MP3N5SGXPJ5IV4HVSM7DZXIY3C22
                   Account: $G ($G)
            System Account: false
                   Expires: never
                 Client ID: 13
                 Client IP: 172.17.0.1 (127.0.0.1:49172)
                       RTT: 1ms
         Headers Supported: true
           Maximum Payload: 1.0 MiB
         Connected Cluster: my_cluster
             Connected URL: nats://127.0.0.1:4222
         Connected Address: 127.0.0.1:4222
       Connected Server ID: NB4JOEMNKGHCUOB6JC7UYPT4TR55BQ4Q7SPGUW4JEM2RP4SOGAXZC2NG
  Connected Server Version: 2.15.4
            TLS Connection: no

    JetStream is not supported in this account
```

### roundtrip ping test

If server needs authorization, the ping test will fail:
```sh
nats rtt --connection-name pingtest
16:47:06 Failed to compute rtt for nats://127.0.0.1:4222: nats: Authorization Violation
nats://127.0.0.1:4222:

   nats://127.0.0.1:4222: failed
```

When server is configured with Nkey:
```sh
nats rtt --connection-name pingtest --nkey user.nk
nats://127.0.0.1:4222:

   nats://127.0.0.1:4222: 539µs
```

### Request/Reply Scatter-Gather - Example request waits for 20s max for 3 replies
Request terminal:
```sh
nats request shipping.quote   '{"order_id":"ord_8w2k","customer":"acme-co","total_cents":4200,"ts":"2026-05-22T10:14:22Z"}' --replies=3 --reply-timeout=20s --nkey user.nkey
```

Reply terminal:
```sh
nats reply shipping.quote --queue carrier-a '{"carrier":"carrier-a","quote_cents":1500}' --nkey user.nk
```

Reply terminal:
```sh
nats reply shipping.quote --queue carrier-b '{"carrier":"carrier-b","quote_cents":1200}' --nkey user.nk
```

Reply terminal (sleeps before reply):
```sh
nats reply shipping.quote --queue carrier-c --command "sh -c 'sleep 10 && echo carrier-c'" --nkey user.nk
```
