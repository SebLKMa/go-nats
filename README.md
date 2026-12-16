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

