docker run -d \
  --name nats-alpine \
  -p 4222:4222 \
  -p 8222:8222 \
  -v $(pwd)/nats.conf:/etc/nats/nats.conf \
  nats:alpine \
  -c /etc/nats/nats.conf
  