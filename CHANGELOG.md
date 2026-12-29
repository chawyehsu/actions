# Changelog

## [1.4.0](https://github.com/chawyehsu/actions/compare/v1.3.0...v1.4.0) (2026-12-29)


### Features

* **setup-darling:** add action to set up Darling ([#6](https://github.com/chawyehsu/actions/issues/6)) ([92a60f9](https://github.com/chawyehsu/actions/commit/92a60f9e45ca749d475b189f626ba6e8b520f7fb))


### Bug Fixes

* **setup-darling:** warm prefix so first exec output is clean ([9bee686](https://github.com/chawyehsu/actions/commit/9bee686f219306103e3984cd6158900bb5b89b1f))

## [1.3.0](https://github.com/chawyehsu/actions/compare/v1.2.0...v1.3.0) (2026-07-26)


### Features

* **create-release:** support source-only releases ([3d4f845](https://github.com/chawyehsu/actions/commit/3d4f84586df096eb48f99d69fcbfcec83b5fbca7))

## [1.2.0](https://github.com/chawyehsu/actions/compare/v1.1.0...v1.2.0) (2026-06-29)


### Features

* **semantic-pr-title:** add PR title validation action ([2448d87](https://github.com/chawyehsu/actions/commit/2448d878771af38b61819bad04aa5e93391c6636))

## [1.1.0](https://github.com/chawyehsu/actions/compare/v1.0.0...v1.1.0) (2026-06-04)


### Features

* **create-release:** add optional checksum generation for artifacts ([2ebe02e](https://github.com/chawyehsu/actions/commit/2ebe02e4eea235ab08a6151c4b41ed52046c73cf))

## [1.0.0](https://github.com/chawyehsu/actions/compare/v0.1.0...v1.0.0) (2026-05-29)


### Features

* **actions:** add create-release action ([279fbca](https://github.com/chawyehsu/actions/commit/279fbcab692d743f28c48d0bedfe8dfb58db700f))
* **release-pr:** add release PR workflow action ([0e686c0](https://github.com/chawyehsu/actions/commit/0e686c09edae7762c64989b8230e6bce484c6f2e))
* **release-pr:** add token input for release PRs ([edf59fa](https://github.com/chawyehsu/actions/commit/edf59fa4353e0944837f332f5faaeb6b3b863f2c))
* **release-pr:** create label if missing before processing PR ([91e5d17](https://github.com/chawyehsu/actions/commit/91e5d17f1efe09aaa7e4e1bf194fea2257b228e3))
* **release-pr:** update release PR labels after tag creation ([88569d2](https://github.com/chawyehsu/actions/commit/88569d24e73d7ba05c6feca0995d4b0bc62662a8))


### Bug Fixes

* **create-release:** add ref_type check and tag default ([97a0f11](https://github.com/chawyehsu/actions/commit/97a0f1183e56c1aa87778b5e4cc9771991d4efbc))
* **create-release:** handle existing release and empty artifacts ([d7b5284](https://github.com/chawyehsu/actions/commit/d7b52847266e64ade94ad0f659fe9d0fc8f61ce4))
* **release-pr:** correct tag variable to version ([39cd923](https://github.com/chawyehsu/actions/commit/39cd92379291d0b7abab56ba04cefb09d7063a31))
* **release-pr:** only update labels for release commits ([ed9c643](https://github.com/chawyehsu/actions/commit/ed9c6438fcdf04fb182986eb5c9ec2d823a55b26))
* **release-pr:** suppress gh api output when checking tag existence ([52bdc7e](https://github.com/chawyehsu/actions/commit/52bdc7e9ba431cba6d8ab1bcf60867669bc8fe77))
* **release-pr:** update token input to private-key ([6e5a9e3](https://github.com/chawyehsu/actions/commit/6e5a9e35a5d3acae7e0cf414adf06d59915c3787))


### Continuous Integration

* **release:** add release workflow and config ([6254aad](https://github.com/chawyehsu/actions/commit/6254aad852cb7fa4ac351ab6d5cdea5dd4cc4474))
