# Хранилище газа

Godot 4.8. Газ идёт из баллона в камеру, в камере убывает по единице, рычагом его можно откачать обратно в баллон.

Архивы с кодом, проектом и собранной игрой: [скачать](https://github.com/OmeNITM/gas-storage/releases/tag/v1)

## Открыть проект

Распаковать `gas-storage-project.zip`, в Godot нажать «Импорт», выбрать `project.godot`, потом F5.

WASD ходить, E вентиль и баллон, держать E на рычаге, Esc отпустить мышь.

## Вставить в свою игру

Нужны только `gas_store.gd` и `storage_chamber.gd`, работают и в 2D, и в 3D.

1. Создать Node, повесить на него `storage_chamber.gd`.
2. Внутрь добавить два Node с `gas_store.gd`: камеру и баллон.
3. В инспекторе указать их в полях `chamber` и `cylinder`, баллону поставить `amount` больше нуля.

Дальше из своих скриптов:

```gdscript
storage.feeding = not storage.feeding  # вентиль
storage.pumping = true                 # рычаг зажат
storage.pumping = false                # отпустил

chamber.units_changed.connect(func(units): label.text = str(units))
```

Начальное число для экрана: `chamber.get_units()`.

## Что где менять

- Скорости: `gas_station.tscn`, узел `Logic`, поля `feed_rate`, `drain_rate`, `pump_rate`, единиц в секунду.
- Вместимость и запас на старте: `Logic/Chamber` и `Logic/Cylinder`, поля `capacity` и `amount`.
- Цвет газа: `Tank/Gas`, параметры шейдера `thin_color` и `thick_color`.
- Подсказки, экран, звук, анимации: `gas_station.gd`.
