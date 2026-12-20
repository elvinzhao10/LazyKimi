# Host compatibility for 2.0.0

Vendor feeds were checked on 2026-12-19. These are separate from installed builds and previous observed compatibility. Newer vendor builds need their own native-session acceptance.

| Host or surface | Vendor feed | Observed compatibility |
| --- | --- | --- |
| Kimi Code CLI | [2.10.1](https://www.kimi.com/code/docs/en/kimi-code-cli/changelog.html) | 2.10.0 hosted workflow; 2.10.1 hook discovery |
| Kimi Code Desktop | [1.7.1](https://www.kimi.com/code/docs/en/kimi-code-desktop/changelog.html) | 1.7.1 native browser |

Use the [host routes](host-routes.md) and [installation guide](../03-install-and-host-verification.md) for the selected native client. Keep native package pins and compatibility variants aligned with the installed host. Mainland releases are the primary targets where distinct channels exist. International editions with equivalent maintained capabilities are untested. Retired editions are outside active 2.0 support.

The 2.0 visual candidate passed Kimi Code Desktop 1.7.1 built-in browser, Canvas filters and worker filters. Native 2.10.1 CLI installation passed. A targeted hosted Kimi 2.10.1 update through Magpie passed using the dedicated visualization tool, advancing source revision 1 to 2 in 12.41 seconds. Check the matching [installation path](../03-install-and-host-verification.md) and [release notes](../../RELEASE_NOTES.md) before upgrading your active workspace.
