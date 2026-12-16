# Changelog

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
