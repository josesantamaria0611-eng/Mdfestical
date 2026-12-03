# MDFESTICAL

- Trabaja exclusivamente en este repositorio. Los recursos y el código deben ser originales o tener licencia compatible y documentada.
- Usa Godot 4, GDScript tipado y GLB. Mantén los sistemas sin dependencias de red para la partida individual.
- `main` recibe versiones estables. `develop` integra cambios. `codex/core` desarrolla sistemas. `claude/assets` desarrolla contenido. Abre ramas `feature/*` para trabajo independiente.
- Codex mantiene `game/core`, física, simulación, controles, red, guardado, pruebas y compilación. Claude mantiene generadores, modelos, materiales y contenido visual. Los adaptadores en `game/core` se modifican mediante coordinación previa.
- Consulta [contratos de integración](docs/INTEGRATION_CONTRACTS.md) antes de cambiar un formato o identificador. Conserva el trabajo ajeno y revisa los recursos antes de reemplazarlos.
- Ejecuta `tools/test.sh` y registra resultados reales. Usa pull requests y commits descriptivos.
