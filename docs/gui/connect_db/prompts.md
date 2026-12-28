
#### 1. Create link connection db :

   `ssh -N metalift-db`
   file config:

1. nano ~/.ssh/config
2. add:

```
Host metalift-db
    HostName metalift.s2w.click
    User dev3
    Port 2222
    LocalForward 127.0.0.1:15433 127.0.0.1:5433
    ExitOnForwardFailure yes
    ServerAliveInterval 60
    ServerAliveCountMax 3
```

3. Connect by:  `ssh -N metalift-db`
