# Owner checklist: ForgeBox for exponentialcms-client

The release workflow (`.github/workflows/release.yml`) turns every tag `v<version>` into a GitHub release with the
package zip attached. Publishing to [ForgeBox](https://www.forgebox.io) (the package registry of CommandBox) needs
an API token of a ForgeBox account; without the secret `FORGEBOX_TOKEN` that job says "skipped" and does nothing.
The package `exponentialcms-client` does not exist on ForgeBox yet: the first publish creates it, owned by the
account of the token.

## 1. A ForgeBox account

Sign in at <https://www.forgebox.io> (or **Register**, with the address that is to own the package, e.g.
info@se7enx.com). Optionally create an organization for 7x under **My Account**, **Organizations**.

## 2. An API token

ForgeBox, the avatar menu, **My Account**, **API Token**: copy the token (create one if none is shown).

## 3. The repository secret

On the server, without printing it (paste the token at the prompt):

```sh
gh secret set FORGEBOX_TOKEN -R se7enxweb/exponentialcms-client-cfml
```

or GitHub, se7enxweb/exponentialcms-client-cfml, **Settings**, **Secrets and variables**, **Actions**,
**New repository secret**: `FORGEBOX_TOKEN`.

## 4. Publish the versions released before

Actions, **Release**, **Run workflow**, tag `v0.0.1` (and every later tag released before step 3). The GitHub job
sees the release exists and leaves it unchanged; the ForgeBox job runs `box publish` (the zip is built from
`box.json`, without tests and tooling) and never publishes a version that is on ForgeBox already. The package then
shows on <https://www.forgebox.io/view/exponentialcms-client>, and every later tag is published by itself.
