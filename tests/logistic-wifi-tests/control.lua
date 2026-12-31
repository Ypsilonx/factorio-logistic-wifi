-- Headless integrační testy modu logistic-wifi (spouští tools/run-tests.sh).
local runner = require("runner")

runner.register(require("cases.channels"))
runner.register(require("cases.transmitter"))
runner.register(require("cases.area"))
runner.register(require("cases.robots"))
runner.register(require("cases.supply"))
runner.register(require("cases.jobs"))
runner.register(require("cases.isolation"))
runner.register(require("cases.numbers"))
runner.register(require("cases.blueprints"))
runner.register(require("cases.compat"))

script.on_init(runner.on_init)
script.on_load(runner.on_load)
script.on_event(defines.events.on_tick, runner.on_tick)
