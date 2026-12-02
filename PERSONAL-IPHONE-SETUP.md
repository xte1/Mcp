# Henge — personal iPhone build

This fork is configured as a personal build with bundle identifier `com.xte1.henge`.
Keep this repository **Private** on GitHub. The workflow is manual-only and does not
publish releases or upload the IPA publicly.

## Device target

- iPhone 12 Pro Max (A14) is within Henge's documented A14-or-newer device floor.
- iOS 17 or later is required by the app.
- Henge's built-in StikJIT helper requires iOS 26 or later. The on-device pairing
  flow requires iOS 27 or later. On older iOS versions, use a supported external
  JIT method such as StikDebug, TrollStore (where supported), or a compatible jailbreak.
- Emulation performance depends on the guest macOS version, memory pressure, and
  thermals. This cannot be guaranteed to be perfectly smooth on an iPhone 12 Pro Max.

## LocalDevVPN values for Henge

Henge's JIT connection targets the phone at **`10.7.0.1`**. The LocalDevVPN
interface address is expected to be in the `10.7.x.x` range. For current
LocalDevVPN builds that expose the newer `/32` fields, use:

| LocalDevVPN setting | Value |
|---|---|
| Device IP | `10.7.0.1/32` |
| Tunnel IP | `10.7.1.1/32` |
| Subnet mask/prefix | `/32` (if the app asks for a prefix) |

These are local tunnel addresses, **not a public VPN server address**. Do not
enter a random public IP. If your LocalDevVPN version presents a different field
layout or rejects `/32`, restore its defaults/update it rather than guessing.

### JIT setup checklist

1. Install LocalDevVPN separately from its official App Store listing:
   https://apps.apple.com/us/app/localdevvpn/id6755608044
2. Connect Wi-Fi first. LocalDevVPN's loopback routing may not work over cellular-only.
3. Disconnect other VPNs temporarily (including Tailscale or ad-blocking VPN profiles).
4. Connect LocalDevVPN and leave it connected while preparing/enabling JIT.
5. In Henge, open Settings → JIT → Set up JIT. On iOS 27, use the in-app pairing
   option and complete **Settings → Privacy & Security → Developer Mode → Pair with Henge**.
6. Tap **Check setup**, then **Enable JIT**.
7. If the connection fails, reboot the iPhone, reconnect Wi-Fi and LocalDevVPN,
   then retry. Import a fresh Remote Pairing file if the pairing was replaced.

The JIT endpoint is `10.7.0.1`; the RSD port can change after boot. Henge's
built-in helper includes Bonjour discovery for `_remotepairing._tcp` and should
not rely solely on a permanently hard-coded `49152` port.

## Build from an iPhone using GitHub

1. Create a new repository named `Henge-Personal` and set visibility to **Private**.
2. Upload the contents of this ZIP to the repository root (not inside another folder).
3. Open Actions → **Build Henge IPA** → **Run workflow**.
4. Wait for the workflow to finish. Download the `Henge-ipa-...` and
   `Henge-tipa-...` artifacts from the successful run.
5. Install the IPA with SideStore/AltStore or the TIPA with a compatible TrollStore
   installation. Your signing method must preserve `get-task-allow` for built-in JIT.

## Important signing note

The source requests `get-task-allow`, but the final signed app only has the
entitlements your signing method actually preserves. Henge now displays a
**JIT signing** status in Settings. If it says **Missing**, JIT will not work
until you reinstall with a compatible signing method. A GitHub Actions build
alone cannot grant Apple's restricted signing entitlements.

## Build limitations

GitHub Actions can compile/package the app, but this environment cannot run Xcode
on your iPhone or verify the resulting IPA on physical hardware. Private repositories
consume more hosted macOS Actions minutes than public repositories. This fork stays
private by design; check your GitHub Actions quota before repeated builds.
