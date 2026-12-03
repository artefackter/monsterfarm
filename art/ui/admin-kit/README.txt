The admin panel's interface (2026-11-28)
========================================

AdminPanelKit.rbxm is the panel of the owner's kit "UIverse Admin V1 [Free]" (the file in the project's root) with
everything that is not interface taken out: no scripts, no events, none of the pages that belong to the kit's
command engine (HD Admin, which is NOT installed in the game). Left: the crown button, the panel with its Commands and
Players pages, the command bar, the toast template - 325 instances.

Cut out by trim.py (kept in the session's scratchpad): the kit converted to XML with `rojo build`, the ScreenGui
"AdminPanel" extracted, scripts and the engine's pages removed, built back to .rbxm with rojo.

Uploaded through Open Cloud as a Model: 112040749096723. In the place it is ServerStorage.AdminPanelKit (a ScreenGui);
PetDebug.server.lua gives a copy to admins only, src/client/AdminPanel.client.lua runs it.

The kit's licence (its READ ME): UI by UIverse, commands by HD Admin; not to be resold.
