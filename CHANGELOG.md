# Changelog

## 0.0.2

- Updated: The client is generated from the kernel's core contract `share/api/exponential-core.openapi.json`
  (schema `32822b8b68a6`, published by se7enxweb/exponential since `d867300022`, before `da5fb4df49c5`), the read API with the editorial, media and access feature sets. The scripts take
  `CONTRACT=core|extended` (default core).
- Added: The operations of the editorial, media and access feature sets: drafts, versions, diff, locks, locations,
  translations, approval, scheduling, preview tokens, uploads, image aliases and focal points, access checks.
- Updated: `GET /resolve` takes `urlAlias`; `path` is deprecated and still accepted.
- Updated: `Content` is one object schema instead of an `allOf`, every cacheable GET takes `If-None-Match`, and eztags
  fields carry `<field>_tags`.
- Added: `scripts/generate.py` generates every operation of the contract, GET, POST, PUT, PATCH and DELETE: a JSON request body is the argument `body` (a struct), sent with `serializeJSON()` as `application/json`; a list argument is an array or a comma separated string and is sent comma separated. `client.getApi(tag)` returns the operations of every tag (`getApi("editorial")` ...); `transports/HttpTransport.cfc` sends a body.
- Updated: `client.resolve()` sends the address as `urlAlias` and as the deprecated `path`, so that older kernels that require `path` still answer.
- Updated: An inline schema whose name another schema has already is numbered instead of replacing it.

## 0.0.1

- Added: The CFML client of the content REST API `/api/content/v1`, generated from the kernel's core contract
  (OpenAPI 3.1, schema da5fb4df49c5) by `scripts/generate.py`: a component per value type with getters and
  `has<Name>()`, and the operations of each tag with every parameter as a named argument.
- Added: `ExponentialClient.cfc` on `cfhttp` and `deserializeJSON()` for Lucee 5.4 and 6, Adobe ColdFusion 2021 to
  2025 and BoxLang: short forms of the operations, `eachChild` and `allChildren` through the cursors, bearer tokens,
  conditional requests (`ExponentialResponse`, ETag and If-None-Match), schema drift and cache tags, and typed
  problems (`ExponentialCMS.Problem.NotFound` ...). `ModuleConfig.cfc` makes it a ColdBox and CommandBox module.
- Added: CI validates the contract, checks that the generated components are current and runs the TestBox specs on
  CommandBox servers of every engine; the Contract workflow regenerates the client from the kernel's current
  contract and opens a pull request; the release workflow attaches the package to the GitHub release and publishes
  it to ForgeBox.
