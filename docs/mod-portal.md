Split one roboport field into several logistic networks that may overlap. Every roboport, chest and robot belongs to exactly one network, so robots of one network never touch the chests of another.

```
before:  [roboport]--one network--[roboport]     every robot serves everything
now:     [main field: shared storage and robots]
            [network 1: production] [network 2: wall]   they may overlap
```

Enjoying the mod? You can support its development:

[![Buy Me a Coffee](https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png)](https://buymeacoffee.com/ypsilonx)

## Features

- Up to 50 separate networks per force, in the same area.
- Every transmitter has a number. Click chests with the Wi-Fi remote and enter it, or click the transmitter first to pick it up.
- The area of a transmitter is any rectangle, set in its window or by circuit signals (width, height, shift right, shift down).
- Building and deconstruction by priority: two circuit signals let a Wi-Fi take over ghosts and deconstruction in its area.
- Name a network, with icons if you like, to remember what it does.
- The map shows every network area with its number and name. Toggle it with a shortcut.
- Robot and inserter research bonuses apply to every network.
- Switches over saves from Logistic Network Channels and its 2.1 fork. Back up your save first.

## Good to know

- A chest belongs to one network only. To pass items on, put an inserter between a requester chest of one network and a passive provider chest of the other.
- Personal logistics and repairs use the main network only. Numbered chests are upgraded by the construction robots of their own network.

## Credits

Based on [Logistic Network Channels](https://mods.factorio.com/mod/LogiNetChannels) by ceresward and its [2.1 fork](https://mods.factorio.com/mod/loginetchannels-21) by enragedbaldrick. MIT license.
