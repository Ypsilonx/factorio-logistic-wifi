# Logistic Wi-Fi guide

[Česká verze](user-guide.md). A short version is in the game under **Tips and tricks**, group Logistic Wi-Fi.

![Transmitter](portal/transmitter-day.png)

## The idea

Ordinary roboports form one **main field**: every robot serves every chest. A **Wi-Fi transmitter** inside the field creates
a separate network with its own chests and robots. There can be many of them and they may overlap.

- The main field is always number **0**, transmitters have numbers from **1**.
- A chest or a robot belongs to exactly **one** network. The number decides, not the position.
- Leave what everybody should use in the main field. Give a Wi-Fi only what should be just for it.

## Your first Wi-Fi

1. Research **Logistic Wi-Fi** and build a transmitter inside the area of your roboports. It needs power.
2. Under **Robot requests** in the transmitter window ask for 10 logistic robots, for example. They fly in from the main field.
3. Turn on **Refill from the main field** in the panel next to the window.
4. Build a requester chest nearby and set a request in it.
5. Take the **Wi-Fi remote** from the shortcut bar, click the transmitter and then the chest.

The robots of the Wi-Fi now fill the chest with items from the main field.

## Something does not work

The transmitter panel usually tells you why.

| What you see | What to do |
|---|---|
| This Wi-Fi has no robots | Set a robot request in the transmitter. A request in a chest alone does not call robots. |
| No free robots in the main field | Add robots to the roboports of the main field or lower the request of another Wi-Fi. |
| Chests are missing items | Turn on "Refill from the main field", or put items into a provider chest with the number of this Wi-Fi. |
| Chests left outside | Enlarge or shift the area, or move the chest. |
| Chests are waiting for an upgrade | Call construction robots to the Wi-Fi. |

## Wi-Fi remote

While you hold the remote, you see all areas and numbers.

| Action | Effect |
|---|---|
| Click a chest, drag over several | opens a keypad for the number |
| Click a transmitter | picks up its number, then just click the chests |
| Right click | returns chests to the main field |
| Shift + click | opens the keypad even with a picked up number |

Change the name and number of a Wi-Fi in the transmitter window. The pencil unlocks the number; chests and chargers change with it.

## Area

Set the width, height and shift in the transmitter panel, for example 5 × 20 along a production line. The largest total size is
a map setting.

![Different area shapes](portal/area-shapes.png)

Four circuit signals do the same: width, height, shift right and shift down (negative values go left and up).

- A signal overrides the number entered by hand, each value separately.
- **Value 0 is the same as no signal**, so the number entered by hand applies.
- An invalid combination changes nothing and the panel reports it.

## Robots

Ask for robots with a request in the transmitter window, or with a circuit signal (the robot item with a count). If both arrive,
the signal wins. When you lower the request, the extra robots return to the main field. Robots inserted by hand stay for good.

They charge only in their own Wi-Fi. When the transmitter is not enough, build **Wi-Fi chargers** inside its area.

![Charger](portal/charger.png)

## Items

A new Wi-Fi is **closed**, its chests exchange items only among themselves. There are two ways to bring items from the main field:

- **Refill from the main field:** the transmitter orders what its chests are missing and returns the rest.
- **Your own crossing:** requester chest of the main field → inserter → provider chest of the Wi-Fi.

Put finished products for everybody into a provider chest with number 0, even in the middle of a Wi-Fi.

## Building, deconstruction and upgrades

The signals **Wi-Fi: build** and **Wi-Fi: deconstruct** with a positive value tell the transmitter to take over the work in its
area. The value is a priority: where areas overlap, the higher one works. Without a signal the main field does the job.

- The Wi-Fi needs construction robots. It orders materials from the main field even with refilling off.
- Finished buildings belong to the main field.
- The deconstruction and upgrade planners also work on numbered chests. An upgraded chest keeps its number and requests.
- Only the main field repairs damaged buildings.

**Example:** an alarm sends `construction robot = 50` and `Wi-Fi: build = 10` to the transmitter at the wall. Robots fly in,
rebuild the wall from ghosts and return when the alarm ends.

## Blueprints and rebuilding

- A transmitter from a blueprint gets a new free number, and its chests and chargers follow it. The name, area and refilling are kept.
- A chest copied without its transmitter keeps the number only if you paste it into the area of the same Wi-Fi.
- A transmitter rebuilt by hand will probably get a different number. Hover one of its chests to see the original one, enter it in
  the transmitter and the chests reconnect.

## Reading stock with wires

A roboport reads only the stock of the main field, a transmitter only the stock of its Wi-Fi. In a transmitter it is off after building.

- On a shared wire the numbers add up. Use red and green wires to tell them apart.
- A transmitter reads its commands from the same wires it sends the stock to. **Robots stored in the chests of the Wi-Fi would
  count as a request to borrow robots.**

## Map

The map shows the areas with their numbers and names. Every player toggles them with the **Wi-Fi on the map** shortcut.

## Other mods and known limits

- Any logistic chest can have a number, including large warehouses from other mods. Tested with Warehousing, AAI Containers,
  Wide Chests Logistic, Bob's Logistics and Pyanodon. Plain warehouses without logistics are not served by robots.
- Personal logistics uses the main field only.
- Ctrl+Z may not undo the upgrade of a numbered chest.
- The upgrade planner does not work on transmitters, chargers and ghosts already taken over by a Wi-Fi.
