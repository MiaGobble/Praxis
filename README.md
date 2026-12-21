<img src="./logo.png" alt="logo" />

# Praxis
A collection of libraries and utilities made by iGottic (Mia Gobble), compiled into one mega-library.

Each of the libraries contained within Praxis can be individually imported into your project as well, with Wally and more.

Praxis contains the following libraries (with "TBD" ones being planned but not implemented):

| Name | Description | Wally Install | Pesde Install |
|------|-------------|---------------|---------------|
| Bucket | Instance tracking and cleanup | https://wally.run/package/miagobble/bucket | https://pesde.dev/packages/miagobble/bucket |
| Symbol | Creates blank userdata that can be turned into a string when coerced | https://wally.run/package/miagobble/symbol | https://pesde.dev/packages/miagobble/symbol |
| Typer | Strict typechecking in runtime implementation | https://wally.run/package/miagobble/typer | https://pesde.dev/packages/miagobble/typer |
| TracebackUtils | Utilities related to debug library | https://wally.run/package/miagobble/traceback-utils | https://pesde.dev/packages/miagobble/traceback_utils |
| SeamStoryUtils | Utilities for Seam stories in UI Labs | https://wally.run/package/miagobble/seam-story-utils | https://pesde.dev/packages/miagobble/seam_story_utils |
| ProgressionUtils | Collection of utilities for currency, quests, and more | https://wally.run/package/miagobble/progression-utils | https://pesde.dev/packages/miagobble/progression_utils |
| Initializer | Safely initializes modules, either ordered or unordered. | https://wally.run/package/miagobble/initializer | https://pesde.dev/packages/miagobble/initializer |
| Signal | A Luau class mockup of Roblox signals and connections | https://wally.run/package/miagobble/signal | https://pesde.dev/packages/miagobble/signal |
| DialogueTree | Dialogue system backend for conversational features with non-player characters | https://wally.run/package/miagobble/dialogue-tree | https://pesde.dev/packages/miagobble/dialogue_tree |
| TagUtils | Simple wrapper for `CollectionService` | https://wally.run/package/miagobble/tag-utils | https://pesde.dev/packages/miagobble/tag_utils |
| Bezier | A bezier curve utility module | https://wally.run/package/miagobble/bezier | https://pesde.dev/packages/miagobble/bezier |
| ValuePacker | Utility for packing and unpacking values into arrays of values | https://wally.run/package/miagobble/value-packer | https://pesde.dev/packages/miagobble/value_packer |
| Oklab | Module for converting Color3 values to and from Oklab color values | https://wally.run/package/miagobble/oklab | https://pesde.dev/packages/miagobble/oklab |
| EffectPlayer | Plays visual effects through VFX plugin standardized format | https://wally.run/package/miagobble/effect-player | https://pesde.dev/packages/miagobble/effect_player |
| Child | Utility function for finding children, with wait behavior | https://wally.run/package/miagobble/child | https://pesde.dev/packages/miagobble/child |
| Optional | Wrapper for `require`; if module doesn't exist, value is `nil` | https://wally.run/package/miagobble/optional | https://pesde.dev/packages/miagobble/optional |
| Badges | A collection of utilities for reading and awarding badges | https://wally.run/package/miagobble/badges | https://pesde.dev/packages/miagobble/badges |
| SerDes | Serialization and deserialization utilities using ValuePacker with buffer support. | https://wally.run/package/miagobble/ser-des | https://pesde.dev/packages/miagobble/ser_des |
| DataStore | DataStore wrapper with serialized table saves and reconciliation support. | https://wally.run/package/miagobble/data-store | https://pesde.dev/packages/miagobble/data_store |
| Input | Utilities related to player input | https://wally.run/package/miagobble/input | https://pesde.dev/packages/miagobble/input |
| RateLimiter | Utilities related to rate limiting | https://wally.run/package/miagobble/rate-limiter | https://pesde.dev/packages/miagobble/rate_limiter |
| Time | Utilities related to time, including for daily rewards | https://wally.run/package/miagobble/time | https://pesde.dev/packages/miagobble/time |
| Binder | Binds OOP classes to Roblox instances | https://wally.run/package/miagobble/binder | https://pesde.dev/packages/miagobble/binder |
| Select | Used to select singular values from a list of arguments | https://wally.run/package/miagobble/select | https://pesde.dev/packages/miagobble/select/ |
| Replicator | Server-to-client diff-based replication system | https://wally.run/package/miagobble/replicator | https://pesde.dev/packages/miagobble/replicator/ |
| Iter | Lazy iterator helpers for Luau | https://wally.run/package/miagobble/iter | https://pesde.dev/packages/miagobble/iter/ |
| Letterbox | Remotes declared as typed Luau values | https://wally.run/package/miagobble/letterbox | https://pesde.dev/packages/miagobble/letterbox |
| Session | Session-style system that binds players to sessions with cleanup and updates | TBD | TBD |
| Flipbook | Utility for managing flipbooks | TBD | TBD |
| Hint | Simple interface based on old Roblox `Hint` instance | TBD | TBD |
| Analytics | Wrapper for Roblox analytics | TBD | TBD |

You can install the entirety of Praxis from Pesde as well:
https://pesde.dev/packages/miagobble/praxis/

The above list can change at any time, especially for parts that are not yet completed.

Praxis is currently early in development and is public to serve as a WIP.

Need support, want to leave suggestions, or chat about Praxis? Join this Discord server: https://discord.gg/Ux9jdhhWxg

<!--moonwave-hide-after-this-line-->

# Building from Source

## Rewrite Requires

In order to have proper type-checking during editing, package dependencies are imported using the `@pkg` alias. It is not usable at runtime however, and must be resolved before use.

The `rewrite-requires` tool automates this, and information on it can be viewed by running `lute rewrite-requires -h`.

## Distribution

### Wally

Rewrite requires using the following command:

```bash
lute rewrite-requires -i src/ -o wally-dist/ -a "pkg=../" -r "pkg=wally.toml"
```

### Pesde

Rewrite requires using the following command:

```bash
lute rewrite-requires -i src/ -o pesde-dist/ -a "pkg=roblox_packages/" -r "pkg=pesde.toml"
```

### Standalone Builds

#### 1. Pesde dependency setup

For publishing reasons, `workspace_members` points at `pesde-dist`, meaning you first have to perform the Pesde distribution step (to allow pesde to find workspace dependencies).

Run the following commands:

```bash
lute rewrite-requires -i src -o pesde-dist/ -a "pkg=roblox_packages/" -r "pkg=pesde.toml"
pesde install
```

#### 2. Rewrite requires

```bash
lute rewrite-requires -i src/Packages/Praxis -o dist/ -a "pkg=roblox_packages/" -r "pkg=pesde.toml"
```

#### 3. Build using Rojo

* For testing (build as place): `rojo build test.project.json --output "Praxis.rbxl"`
* For distribution (build as model): `rojo build build.project.json --output "Praxis.rbxm"`

# SCDS Rating
<img src="./.moonwave/static/oib.png" alt="SCDS OIB Rating" width="175.5" height="167.75">