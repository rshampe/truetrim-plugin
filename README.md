# True Trim

The True Trim plugin for the RuneScape Client API.

## Permissions

### `httpAccess` — Required

HTTP access is required to communicate with [truetrim.rs](https://truetrim.rs), where the True Trim requirements are managed.
The plugin uses this connection to sync your progress with your account on the website, enabling features such as hiscores, public profiles, and more.

### `trackingAccess` — Optional

Tracking access is used to obtain a unique identifier for your character, and is only used locally on your device.
This permission is not strictly required, but without it, you'll need to re-authenticate whenever you change your character's name.

### `chatAccess` — Optional

Chat access is used to write progress updates to the chat box, such as:<br>
<sub>*Mine all eight sapphire rocks in Erjolf’s cave: 6/8*</sub>


# Development

*bin/dev* starts tmux and runs fswatch (*bin/pwatch*) on `dev/` and `truetrim/` and syncs over any changes to the plugin destination.
Debug flag enables some preprocessing to enable otherwise commented out debug code, prefixed with `--DEBUG`.
```bash
dev --debug
```

**RuneScape development environment**<br>
Enable the *dev* plugin either via `prl dev` or the plugins interface. This will automatically set permissions for the main plugin, which can then be reloaded via the Reload button.
