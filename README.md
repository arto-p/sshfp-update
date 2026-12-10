# sshfp-update

Systemd services and timers for periodically updating DNS SSHFP records. The
host list is discovered through DNS AXFR zone transfers, and SSHFP records are
generated and published using the ssh-keyscan command.

## Building

```bash
make rpm
dnf install <path-to>/sshfp-update-*.rpm
```

## Usage

```bash
systemctl enable --now sshfp-update.timer
systemctl start sshfp-update.service
systemctl status sshfp-update.service
```

## Parameters

You can pass serveral parameters to the service by creating a drop-in file in
`/etc/systemd/system/sshfp-update.service.d/override.conf` with the following
content (or via `systemctl edit sshfp-update.service`):

```ini
[Service]
Environment=<VARIABLE>=<VALUE>
```

The variables:

- `DOMAIN`: The domain to query for AXFR zone transfers. (default: `hostname
  -d`).
- `NAMESERVER`: The nameserver to query for AXFR zone transfers. (default: `dig <domain> ns`).
- `ZONE_FILE`: The path to the zone file to write the SSHFP records to.
  (default: `/var/named/zones/<domain>.sshfp`).
- `TRACE`: Enable debug output. (default: `noxtrace`).
