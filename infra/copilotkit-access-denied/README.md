# CopilotKit access-denied page

Friendly page shown to people who sign in to CopilotKit successfully but are not in the
`copilotkit-local-evaluators` group. It replaces Authentik's built-in denial.

Enforcement lives in the OAuth2 authorization flow, so no token is issued to a non-member:
a redirect stage sends them to `https://access.lab.innotel.us/` before the flow completes.
Members skip the stage and sign in normally.

## Files

| File | Purpose |
| --- | --- |
| `index.html` | The page itself (inline CSS, CopilotKit colour tokens and type) |
| `mark.svg` | CopilotKit mark, copied from the dashboard |
| `jakarta-*.woff2` | Plus Jakarta Sans 400/500/600, self-hosted so no font CDN is needed |
| `apply-authentik.sh` | Idempotent script that creates and wires the Authentik objects |

## Deploying the page

It is served by a small nginx container on `.71`, with the edge in front of it:

```
# docroot on the server
/root/access-denied/html

# container (port 8099 on the host)
docker run -d --name access-denied --restart unless-stopped \
  -p 192.168.1.71:8099:80 \
  -v /root/access-denied/html:/usr/share/nginx/html:ro nginx:alpine
```

The public hostname is a Cerulean/NPM proxy host (`id 330`):

```
access.lab.innotel.us  ->  http://192.168.1.71:8099   (wildcard cert 6, ssl_forced, http2)
```

To publish an edited page, copy the files up — the docroot is a bind mount, so no restart is needed:

```
scp infra/copilotkit-access-denied/index.html \
    infra/copilotkit-access-denied/mark.svg \
    infra/copilotkit-access-denied/jakarta-*.woff2 \
    root@192.168.1.71:/root/access-denied/html/
```

## Re-running the Authentik script

```
scp infra/copilotkit-access-denied/apply-authentik.sh root@192.168.1.71:/root/
ssh root@192.168.1.71 '/root/apply-authentik.sh'
```

It is safe to re-run at any time; it only creates or corrects what is missing and prints
`ok: non-members -> https://access.lab.innotel.us/ | members -> app` on success. It reads its
API token from the `cerulean-authentik` container, so it must run on `.71`.

What it manages:

- redirect stage `copilotkit-denied-redirect` (static target: the page)
- a stage binding on the authorization flow `default-provider-authorization-implicit-consent`
- a **negated** `copilotkit-group-access` policy binding on that stage binding, so the stage
  runs only for non-members
- cleanup of any policy bound to the flow itself, which would deny members outright
- keeps the application-level policy binding disabled (Authentik's app denial page cannot be
  customised, so the tile stays launchable and non-members land here instead)

## Verifying

```
curl -s -o /dev/null -w '%{http_code}\n' https://access.lab.innotel.us/    # 200
```

- Non-member: the authorization flow ends at `https://access.lab.innotel.us/`.
- Member: the flow completes and the app callback receives a code.

Note: because the app-level binding is disabled, anyone with an Authentik account can launch
the tile; the gate is at sign-in. Re-enabling that binding restores a hard block at the tile,
but the denial shown there is Authentik's default page again.
