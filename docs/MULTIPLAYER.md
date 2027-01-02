# Private multiplayer

Players enter a display name and either create a room or join with its six-character code. The compact lobby lists the host as player one and the guest as player two. The host selects Normal, Classic, Quick, or Shared under Match settings and can start once the second seat is filled. The guest sees the selected mode. The prize shown in the briefcase is fictional.

## Browser rooms

On [GitHub Pages](https://voltrezzz.github.io/rps-minus-one/) choose **Multiplayer**, type a name and select **Create room**. Share the six-character code with one friend. They open the same link, type their name and code, and select **Join room**. Leave both game tabs in the foreground during play. The host selects the mode and clicks **Start match**.

Keep the host window visible while joining. If the host browser suspends the game, the guest may connect to WebRTC without receiving a lobby. After 15 seconds the guest can retry. A browser that cannot establish a transport times out after 25 seconds. If you refresh the guest page in the lobby, use the same code again. The host allows six seconds for the old tab to answer before releasing a stale seat. A suspended guest tab may lose its lobby seat during this check.

Run `node --test tests/web_rooms_test.mjs` with Node 22 or newer to check the admission and timeout paths without using the public room directory.

For web builds with an empty `multiplayer/server_url`, PeerJS Cloud connects the two browsers by room code. The game then exchanges JSON over an ordered WebRTC data channel. PeerJS uses its default STUN and TURN services for connectivity. Networks that block signaling or WebRTC may prevent joining. The host browser runs the C++ timed session. Use browser rooms with trusted friends because a modified host can inspect private inputs. A dedicated server can hold that authority independently.

Both transports run the same room logic in `game/room_service.gd`. Each seat is bound to its connection. The service checks host permissions and revisions, reveals pairs only after both commitments, and publishes results after both final choices. The snapshots omit live chamber positions. Each client mirrors the shared snapshot so its own gestures and score appear first.

## Multiplayer modes

The host chooses the mode before starting. A 2.1-second wake-up precedes the first selection clock. X stands halfway between the seats, outside the edge of the table.

**Shared** gives X a single six-chamber revolver with one live round. X fires at the loser of each decisive round. A blank lets both players continue. The next loss advances the same cylinder, even if the loser changes. Three consecutive draws remove one remaining blank, if available. Only X holds the gun, so players cannot redirect. The survivor receives the full fictional prize.

**Classic** is first to five points. **Quick** is first to three.

**Normal** remains the default. It uses the same draw penalties and chamber counts as offline play. The loser has 1.6 seconds to press F or click the ring to turn on X. A live redirect splits the prize equally. A blank redirect ends with the other player receiving the full prize. A disconnect during active play closes the room in this first version. There is no reconnect or host migration.

## Dedicated server test

Build the Linux extension as described in [GODOT.md](GODOT.md), then start the headless server from the repository root.

```bash
godot --headless --path game --script "$PWD/server/rooms.gd"
```

It listens on loopback port 8787. Start two desktop clients with `godot --path game` on the same machine. For desktop clients you can also set `MINUS_ONE_SERVER` to the WebSocket URL. To run the two-client integration check, leave the server running and use the following command.

```bash
godot --headless --path game --script "$PWD/tests/godot/online_test.gd"
```

Append `-- shared` to the integration command for a full Shared match. The default test plays Classic.

## Optional dedicated hosting

Run the same script on an always-on Linux host with Godot 4.7.2 and the matching Linux native library. Run one process for the in-memory rooms. Put an HTTPS reverse proxy in front of the server with WebSocket upgrades enabled. The default listener stays private to that host. Set `MINUS_ONE_BIND` or `MINUS_ONE_PORT` where needed for the hosting setup.

In the web export's source, set `multiplayer/server_url` in `game/project.godot` to the proxy's public `wss://` URL. Deploy that web export to GitHub Pages. Test from two different devices using the actual Pages URL to confirm the proxy, room handoff, and match clocks work across the internet.
