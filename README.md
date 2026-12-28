# iCommDesk

Remote support from [iComm Solutions](https://www.icommsolutions.co.uk), Northampton. It is
[RustDesk](https://github.com/rustdesk/rustdesk) 1.5.0 with iComm's name, look and server built in.

There are two programs, made from the same source, for Windows and Mac:

- **iCommDesk** is for customers. It shows an ID and a one-time password, and can only be connected to.
- **iCommDesk-Tech** is for iComm's staff. It has everything: remote control, file transfer, chat, terminal and so on.

## What we changed

The first commit is RustDesk 1.5.0 exactly as released, with `libs/hbb_common` copied in. Everything after it is ours,
so `git diff <first commit>` is the full list. In short: name, icons and colours; the customer's home screen; and the
server, which is fixed. Renaming the file or changing the settings cannot point iCommDesk at another server, because the
file is signed in iComm's name.

## Building

Every push to `main` builds both programs on GitHub (`.github/workflows/icommdesk.yml`), then starts them on a clean
Windows machine and takes pictures. Download them from the run's page.

Signing is off until these repository variables exist: `SIGNING` = `on`, `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`,
`SIGNING_PROFILE`. It uses Azure's sign-in for GitHub (OIDC), so no key or password is stored here. The `signing`
environment must be limited to `main` and need a person's approval, because this repository is public.

## Updating to a newer RustDesk

Bring in the new release over the first commit's files, re-apply our changes, build, and try both programs before
giving them to anyone. Watch RustDesk's releases for security fixes.

## Licence

[AGPL-3.0](LICENCE), the same as RustDesk. Copyright © Purslane Tech Pte. Ltd. and RustDesk contributors; changes
© 2026 iComm Solutions. iComm Solutions is not connected with or endorsed by RustDesk.
