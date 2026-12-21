---
title: Making Home Assistant useful
description: Bring devices in first, then build dashboards and automations around them.
---

The goal is to make the house easier to use. Start with a few devices that work
reliably, give them proper room names, and build from there.

## Put the controller near the devices

For cameras, bulbs, radios, and local discovery, a Home Assistant OS VM at home
is a better fit than a VPS pod. It keeps local automations working when the VPN
or internet is down and gives USB radios somewhere sensible to live. A VPS can
still host the external portal and supporting services.

Don't turn on `hostNetwork` on a VPS expecting it to discover the home LAN.
Multicast discovery doesn't normally cross a routed WireGuard connection. Manual
IP configuration can work for some integrations; Matter, Thread, Zigbee, and
Bluetooth need their actual network/radio requirements checked.

Before moving an existing instance, take a Home Assistant backup, separately
verify the `/config` volume backup, and restore into the home instance. Stop the
old instance before the restored one starts controlling devices. Never run two
active copies of the same automations.

## Add devices in this order

| Device family | Starting point | Check first |
| --- | --- | --- |
| Reolink | Built-in Reolink integration, using a camera/NVR's local address | Exact model, firmware, local account and supported protocols |
| Bulbs | The manufacturer's integration, ZHA, Zigbee2MQTT, or Matter as appropriate | Actual model and radio; Wi-Fi doesn't imply Matter |
| Roomba/Braava | Built-in iRobot integration | Model support and local credentials; Scooba isn't promised by this integration |
| Samsung appliances | SmartThings integration | Current API subscription requirements and exposed appliance states |
| Echo devices | Alexa Smart Home integration | Account linking and which entities should be exposed |
| MyQ garage | Investigate a compatible local controller | The built-in MyQ integration was removed; don't plan around it |
| Litter boxes | Confirm exact model and documented integration first | Keep physical safety features and scheduling intact |

Reolink can work locally, but battery-powered models and NVR-connected devices
have different requirements. The iRobot integration also has model exclusions.
Samsung's official SmartThings API currently requires a paid API plan. Check that
before spending time on setup. The manual Alexa route requires public HTTPS and
an Alexa skill/AWS setup; the Home Assistant hosted option is less work but has
its own terms and subscription. No accounts or subscriptions are created by this repo.

Sources: [Reolink](https://www.home-assistant.io/integrations/reolink/),
[iRobot](https://www.home-assistant.io/integrations/roomba/),
[SmartThings](https://www.home-assistant.io/integrations/smartthings/),
[Alexa](https://www.home-assistant.io/integrations/alexa.smart_home/),
[MyQ removal](https://www.home-assistant.io/blog/2023/11/06/removal-of-myq-integration/),
[Zeroconf](https://www.home-assistant.io/integrations/zeroconf/).

## Give the dashboard real entities

The regular Overview dashboard stays editable in the UI. Add devices to areas,
then use room cards, light tiles, camera previews, and a vacuum control card.
The Git-managed **The Lodge** dashboard provides a dark overview of actual lights,
robots, covers, unavailable entities, and low batteries. **Media** shows active
players. They use built-in cards and templates, with no guessed entity IDs or
custom card downloads.

The bundled notification blueprint lives under **Settings → Automations & scenes
→ Blueprints**. Select a real status entity, the raw state it reports, a short
stability delay, and the notification action. Good first uses are laundry done
and a robot reporting an error. State transitions missed while Home Assistant is
offline aren't replayed, and a pending delay resets on restart. This is a convenience
notification, not a safety alarm.

## Authentication and useful automations

Use Home Assistant's own accounts and companion app authentication. A blanket
browser login redirect in front of it can break mobile apps, callbacks, and
device integrations. Authentik is useful for the operations portal; it doesn't
automatically give every application native OIDC support.

Start with a laundry notification, a robot-stuck notification, and an evening
lighting scene. Test them manually, then check an automation trace. Leave garage
movement, appliance starts, pet care, and unattended cleaning behind deliberate
controls until their device states and physical behavior are understood.

## Connect the phone app

The Companion app needs Home Assistant's native authentication, API and WebSocket
endpoints. An extra browser sign-in in front of those endpoints can interrupt
setup and background connections.

The `home-assistant-access` Terraform module manages exact-host Cloudflare Access
exceptions for the two Home Assistant aliases. It keeps the tunnel and leaves
other applications' policies alone. Verify an active owner and an unauthenticated
API response of 401 before applying it. This passes authentication to Home
Assistant; it doesn't make the API anonymous.

Enter the public HTTPS address manually in the Companion app, then sign in with
the Home Assistant account. Enable MFA from that account's Security page. Check
that `/api/websocket` reaches Home Assistant and asks for authentication, rather
than returning a Cloudflare login page. A successful web page load alone doesn't
verify the mobile connection.

Reference: [Home Assistant authentication API](https://developers.home-assistant.io/docs/auth_api/).
