# Supermassive Black Hole

Стартовый проект Roblox с Rojo 7. Структура проекта описана в `default.project.json`.

- `src/client` — клиентские скрипты.
- `src/server` — серверные скрипты.
- `src/shared` — модули для клиента и сервера.

## Открыть локальную сборку

Запусти из корня проекта в PowerShell и открой `build/SupermassiveBlackHole.rbxlx` в Roblox Studio.

```powershell
New-Item -ItemType Directory -Force build | Out-Null
& .\.tools\rojo\rojo.exe build -o .\build\SupermassiveBlackHole.rbxlx
```

## Синхронизировать правки со Studio

Открой локальную сборку в Roblox Studio. Из корня проекта запусти команду и в Studio выбери **Plugins → Rojo → Connect**.

```powershell
& .\.tools\rojo\rojo.exe serve
```
