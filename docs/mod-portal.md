Split one roboport field into several logistic networks that may overlap. Every roboport, chest and robot belongs to exactly one network, so robots of one network never touch the chests of another. Your mall, production and walls each get their own robots, without leaving gaps between roboports.

![Two overlapping networks, each moves only its own items](https://raw.githubusercontent.com/Ypsilonx/factorio-logistic-wifi/main/docs/portal/tip-overview.gif)

```
before:  [roboport]--one network--[roboport]     every robot serves everything
now:     [main field: shared storage and robots]
            [network 1: production] [network 2: wall]   they may overlap
```

Enjoying the mod? You can support its development:

[![Buy Me a Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://buymeacoffee.com/ypsilonx)

## Quick start

1. Research Logistic Wi-Fi and build a transmitter inside your roboport field.
2. Ask for robots in the transmitter window. They fly in from your roboports.
3. Turn on "Refill from the main field".
4. Take the Wi-Fi remote, click the transmitter, then click the requester chests it should serve.

![From building a transmitter to a filled chest](https://raw.githubusercontent.com/Ypsilonx/factorio-logistic-wifi/main/docs/portal/tip-start.gif)

More in Tips and tricks in the game and in the [guide](https://github.com/Ypsilonx/factorio-logistic-wifi/blob/main/docs/user-guide.en.md).

## Features

- Up to 50 separate networks per force, in the same area.
- Every transmitter has a number. Click chests with the Wi-Fi remote and enter it, or click the transmitter first to pick it up.
- The area of a transmitter is any rectangle, set in its window or by circuit signals (width, height, shift right, shift down).
- Robots are borrowed from the main field on request, by hand or by a circuit signal, and return when no longer needed.
- Refilling from the main field on demand. Without it the network is closed.
- Building and deconstruction by priority: two circuit signals let a Wi-Fi take over ghosts and deconstruction in its area.
- Name a network, with icons if you like, to remember what it does.
- The map shows every network area with its number and name. Toggle it with a shortcut.
- Deconstruction and upgrade planners work on numbered chests, and blueprints keep the whole setup.
- Logistic chests and warehouses of other mods can join a network. Tested with Warehousing, AAI Containers, Wide Chests Logistic, Bob's Logistics and Pyanodon.
- Robot and inserter research bonuses apply to every network.
- Switches over saves from Logistic Network Channels and its 2.1 fork. Back up your save first.

## See it in action

Assign chests with the Wi-Fi remote:

![Dragging the remote over chests and entering a number](https://raw.githubusercontent.com/Ypsilonx/factorio-logistic-wifi/main/docs/portal/tip-remote.gif)

Build and deconstruct by circuit signals:

![Robots of a network build a wall and remove it again](https://raw.githubusercontent.com/Ypsilonx/factorio-logistic-wifi/main/docs/portal/tip-jobs.gif)

## Good to know

- A chest belongs to one network only. To pass items on, put an inserter between a requester chest of one network and a passive provider chest of the other.
- Personal logistics and repairs use the main network only. Numbered chests are upgraded by the construction robots of their own network.

## Credits

Based on [Logistic Network Channels](https://mods.factorio.com/mod/LogiNetChannels) by ceresward and its [2.1 fork](https://mods.factorio.com/mod/loginetchannels-21) by enragedbaldrick. MIT license.
