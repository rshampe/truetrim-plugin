# TrueTrim

The TrueTrim plugin for the RuneScape Client API.

## Permissions

### `httpAccess` — Required

HTTP access is required to communicate with [truetrim.rs](https://truetrim.rs), where the True Trim requirements are managed.
The plugin uses this connection to sync your progress with your account on the website, enabling features such as hiscores, public profiles, and more.

### `trackingAccess` — Optional

Tracking access is used to obtain a unique identifier for your character, and is only used locally on your device.
This permission is not strictly required, but without it, you'll need to re-authenticate whenever you change your character's name.


# Development

```
ppr truetrim
ppe truetrim httpAccess
ppe truetrim trackingAccess
prl truetrim
```
