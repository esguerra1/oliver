# Skills de Velo de Éter

El método está adaptado de [Claude Code Game Studios](https://github.com/donchitos/claude-code-game-studios) (Donchitos, licencia MIT, copia en
`LICENSE-claude-code-game-studios.txt`), versión `abc0de7`. Se reescribió para este juego: Godot 4.4, web en celular y salas WebRTC.

| Aquí | Sale de |
|---|---|
| `mejorar-juego` | quick-design, team-combat, team-polish, bug-report |
| `combate` | guías de género action-rpg, soulslike, character-action y survivors-like |
| `progresion` | guías action-rpg, action-roguelite, co-op, mmo y pet-raising; game-designer |
| `arte-y-efectos` | dirección de arte, technical-artist, sound-designer y ux-designer |
| `identidad-visual` | arte del propio juego, medido con `medir_arte.py`; Dead Cells (Motion Twin) y Hyper Light Drifter |
| `pixel-art` | Pixelblog 1, 9, 20, 21, 29, 33, 43, 44, 45, 52, 53, 56 y 58 (slynyrd.com), Pixel Parmesan, curso de Les Forges en OpenGameArt, charla de Mariel Cartwright |
| `programacion` | documentación de Godot 4.4, GDQuest, Gaffer On Games (snapshot interpolation) |
| `nueva-zona` | team-level, team-combat, reglas de IA |
| `revisar-balance` | balance-check |
| `probar-online` | security-audit, reglas de red |
| `rendimiento` | perf-profile, soak-test |
| `publicar` | smoke-check, release-checklist |

Con lo que servía de otras skills públicas, leídas enteras o por capítulos y reescritas para este juego (enero de 2027):

| Aquí | Sale de |
|---|---|
| `combate`, `nueva-zona` | [mengto/skills](https://github.com/mengto/skills) `e822e1e`, MIT: design-action-combat, design-game-encounters, game-bosses, tune-enemy-ai, pixel-game |
| `arte-y-efectos` | la misma (create-game-vfx, game-vfx, pixel-game); [skills-for-antigravity](https://github.com/omer-metin/skills-for-antigravity) `e8dcf4e`, Apache 2.0: vfx-realtime; [godotprompter](https://github.com/jame581/godotprompter) `30da60c`, MIT: particles-vfx |
| `pixel-art` | skills-for-antigravity: pixel-art-sprites; [motion-design-skills](https://github.com/iart-ai/motion-design-skills) `1af5229`, MIT: animation-principles |

`find-skills` es la original de [Vercel](https://github.com/vercel-labs/skills) (licencia MIT, copia en su carpeta), versión `d39719a`, sin cambios: busca skills
públicas. Las que se instalen se leen antes enteras y solo con el sí de la persona. En la nube se lanza con
`NODE_USE_ENV_PROXY=1 npx skills find tema`; sin eso, da «Search request failed».

No se copiaron los 49 agentes, los guiones automáticos (hooks), los permisos ni las skills de Unity, Unreal, equipos y sprints.
