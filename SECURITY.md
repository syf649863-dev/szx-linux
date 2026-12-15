# Security notes

`RDP_PASSWORD` is intentionally required at runtime and is never stored in this repository or Docker image. Configure it as a sealed Railway environment variable. The only RDP account is the non-privileged user `szx`.

Use a long, unique password. A Railway TCP Proxy exposes the RDP listener to the public internet, so treat its host and port as sensitive connection details. Rotate the password if it is exposed.

The container runs a graphical desktop and is not a hardened multi-user terminal server. Restrict access, do not share credentials, and persist important files outside the container. It refuses root RDP login, requires TLS from xrdp, and does not grant the RDP user sudo privileges.
