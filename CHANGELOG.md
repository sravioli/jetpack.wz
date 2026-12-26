# Changelog
All notable changes to this project will be documented in this file. See [conventional commits](https://www.conventionalcommits.org/) for commit guidelines.

- - -
## [0.4.2](https://github.com/sravioli/jetpack.wz/compare/acc883d9d39b3920f861cb7fc1f01def64c7462d..0.4.2) - 2026-12-26
#### Bug Fixes
- (**lock**) raise when the lockfile cannot be read - ([acc883d](https://github.com/sravioli/jetpack.wz/commit/acc883d9d39b3920f861cb7fc1f01def64c7462d)) - sravioli
- (**ops**) refuse to delete a path that cmd.exe would split - ([ec47792](https://github.com/sravioli/jetpack.wz/commit/ec47792417cf9b7764f0fea7bbec93b3760862d8)) - sravioli

- - -

## [0.4.1](https://github.com/sravioli/jetpack.wz/compare/5f63e0412f119c1690288a1f7e95e81051ac91fc..0.4.1) - 2026-12-26
#### Bug Fixes
- (**setup**) wait for another WezTerm's first install instead of giving up - ([3a2d934](https://github.com/sravioli/jetpack.wz/commit/3a2d9340ddd7783032eedbe7652e550eb3a16777)) - sravioli
#### Documentation
- (**readme**) rewrite in plain language - ([576fdd7](https://github.com/sravioli/jetpack.wz/commit/576fdd78796f49fc7f60453e05abf962e2d60f4e)) - sravioli
- pin jetpack at ^0.4 in the self-update example - ([5f63e04](https://github.com/sravioli/jetpack.wz/commit/5f63e0412f119c1690288a1f7e95e81051ac91fc)) - sravioli

- - -

## [0.4.0](https://github.com/sravioli/jetpack.wz/compare/62f925603963ba7f5b633417a241c788769bdc38..0.4.0) - 2026-12-14
#### Features
- (**status**) flag plugins whose spec no longer accepts the lock - ([612b9bf](https://github.com/sravioli/jetpack.wz/commit/612b9bf6c6c897d229ce85a6645ad593f320a13c)) - sravioli
#### Bug Fixes
- (**api**) require warp 1.0.1 or newer - ([2f86174](https://github.com/sravioli/jetpack.wz/commit/2f86174b761fa910f4cf432bc794b96b4455587c)) - sravioli
- (**git**) run git without terminal or credential prompts - ([b7defcc](https://github.com/sravioli/jetpack.wz/commit/b7defcce437f7cc04fe7ad3740af35dac4c45faa)) - sravioli
- (**hook**) drop a stale plugin bootstrap snapshot - ([1045160](https://github.com/sravioli/jetpack.wz/commit/1045160b491688086e34789d3870553c1e882d20)) - sravioli
- (**lock**) build the plugin lock atomically and expire one without since - ([4ef0087](https://github.com/sravioli/jetpack.wz/commit/4ef0087623badc4f3af01969bcc85e57246f39c5)) - sravioli
- (**lockfile**) accept only hex hashes as commits - ([051362f](https://github.com/sravioli/jetpack.wz/commit/051362f6a100e5440f8a13f70471f7a217734211)) - sravioli
- (**spec**) refuse two specs that share a clone directory - ([6e3720e](https://github.com/sravioli/jetpack.wz/commit/6e3720e00ee5b3a795711a20c2fe10e55819229a)) - sravioli
- (**sync**) install plugins that preclone just cloned - ([22db4a2](https://github.com/sravioli/jetpack.wz/commit/22db4a2e8d57980af360a976e28413a485c2fe4e)) - sravioli
- do not clone a failed plugin again on every reload - ([6e3faf7](https://github.com/sravioli/jetpack.wz/commit/6e3faf7dc59532d139422112941301dafa3eb0e0)) - sravioli
#### Continuous Integration
- pin release actions to commit SHAs - ([c352856](https://github.com/sravioli/jetpack.wz/commit/c352856841f902e28752c0704366160e936462aa)) - sravioli
- install selene from its release binary - ([62f9256](https://github.com/sravioli/jetpack.wz/commit/62f925603963ba7f5b633417a241c788769bdc38)) - sravioli

- - -

## [0.3.0](https://github.com/sravioli/jetpack.wz/compare/86170cb32ed051bd7556d59c328bdcf965d4bedd..0.3.0) - 2026-11-29
#### Features
- ![BREAKING](https://img.shields.io/badge/BREAKING-red) (**spec**) pass opts to setup, add init, dependencies and dev - ([86170cb](https://github.com/sravioli/jetpack.wz/commit/86170cb32ed051bd7556d59c328bdcf965d4bedd)) - sravioli

- - -

## [0.2.0](https://github.com/sravioli/jetpack.wz/compare/502ea728f7d3a81ec7900746e253cb0b6c525c96..0.2.0) - 2026-11-23
#### Features
- install in parallel, add enabled/opts/config to specs, time loads in doctor - ([85c12f6](https://github.com/sravioli/jetpack.wz/commit/85c12f65c5323f65a89d4d47ac0f5e0e445bfee7)) - sravioli
#### Documentation
- state the public API, disabled plugins and what is not supported; bump on perf commits - ([a161bf8](https://github.com/sravioli/jetpack.wz/commit/a161bf89806dc23b300db65a6e37782ace21ffdf)) - sravioli
#### Tests
- find a Lua 5.4 interpreter for the lock test - ([e42529f](https://github.com/sravioli/jetpack.wz/commit/e42529f1f79410941c5f4274c31f16b828479090)) - sravioli
- run five real processes against the lock, spec jetpack.deps - ([5decbcb](https://github.com/sravioli/jetpack.wz/commit/5decbcba567f6036835310b5224a4018d81b4148)) - sravioli
#### Continuous Integration
- (**lint**) install selene from its release binary - ([502ea72](https://github.com/sravioli/jetpack.wz/commit/502ea728f7d3a81ec7900746e253cb0b6c525c96)) - sravioli
#### Style
- fix lint, format and api doc for the spec fields - ([8193826](https://github.com/sravioli/jetpack.wz/commit/8193826c872cdbbf50a4bd44328c937dbab4dc40)) - sravioli

- - -

## [0.1.1](https://github.com/sravioli/jetpack.wz/compare/be6b7d85b61bb809feaba4ee8acd839757c3b067..0.1.1) - 2026-11-23
#### Performance Improvements
- (**git**) clone without a blob filter - ([be6b7d8](https://github.com/sravioli/jetpack.wz/commit/be6b7d85b61bb809feaba4ee8acd839757c3b067)) - sravioli

- - -

## [0.1.0](https://github.com/sravioli/jetpack.wz/compare/3391966136e62e7cad6fad9c0ac1768d4e43d244..0.1.0) - 2026-11-23
#### Features
- (**lock**) version the lockfile and rely on warp's write_file - ([dcf41ed](https://github.com/sravioli/jetpack.wz/commit/dcf41ed47246ed3908a1155d2a1970f9b1e35cff)) - sravioli
- (**mosaic**) add the status, updates and progress modules - ([bbba5bf](https://github.com/sravioli/jetpack.wz/commit/bbba5bf5dbf8acc0964148cf4f22c0e66def96ee)) - sravioli
- (**picker**) add the plugin picker with menus, results and shortcuts - ([878fa21](https://github.com/sravioli/jetpack.wz/commit/878fa21257e327a76d2fae4539348c9b274cd008)) - sravioli
- pin plugins with specs, a lockfile and git operations - ([514e5b3](https://github.com/sravioli/jetpack.wz/commit/514e5b394246f4067e0628d05e4eeba7808a9043)) - sravioli
#### Documentation
- (**api**) generate the API reference from the LuaLS annotations - ([15d43e3](https://github.com/sravioli/jetpack.wz/commit/15d43e3b0d5ae27e1351ab88d2e59bb67a497f89)) - sravioli
- (**readme**) add the readme in the standard plugin format - ([9ecf927](https://github.com/sravioli/jetpack.wz/commit/9ecf927da1ce27ca23997eb2afdf7467fba85881)) - sravioli
- (**screenshots**) add the generated screenshots - ([b77e6a8](https://github.com/sravioli/jetpack.wz/commit/b77e6a8a6c45fa0ff5ee56d168053fac53d3cce2)) - sravioli
- (**screenshots**) add scripts that generate the screenshots - ([9975d28](https://github.com/sravioli/jetpack.wz/commit/9975d28ad86ef4b39ee47cd5a3e044ab9b30ab50)) - sravioli
- add community files and a minimal bug report config - ([8c0b9b1](https://github.com/sravioli/jetpack.wz/commit/8c0b9b1a5156e7300f7d60ecfce2fcd8d5af1f82)) - sravioli
#### Tests
- add specs for git, state and api - ([cd34f36](https://github.com/sravioli/jetpack.wz/commit/cd34f36bb7166e9a14e4e7f6c0d3f491c146b608)) - sravioli
- add specs with a wezterm mock and real git - ([556362a](https://github.com/sravioli/jetpack.wz/commit/556362a3948a74c5b167f1ac9a713200af850ad7)) - sravioli
#### Continuous Integration
- add lint, test, commit, file and release workflows - ([4821395](https://github.com/sravioli/jetpack.wz/commit/48213957908c7d49909d426943fd879346fd79b9)) - sravioli

- - -

Changelog generated by [cocogitto](https://github.com/cocogitto/cocogitto).