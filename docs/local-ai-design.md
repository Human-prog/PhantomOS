# PhantomOS Local AI Design (Phase 7)

## Purpose

Define how PhantomOS implements optional local AI capabilities. AI functionality is
**optional and must not be required for the operating system to boot.**

## Design principles

| Principle | Implementation |
|-----------|---------------|
| Optional | AI components are not required for boot; system is fully usable without any model installed |
| No root access | AI tools run as the live user with no elevated privileges |
| No auto-execution | AI-generated commands never execute automatically |
| No permission bypass | AI cannot bypass the operating system's permission controls |
| Offline-first | Models run locally; no cloud model downloads or telemetry by default |
| User-controlled | User explicitly initiates any AI interaction |

## What problem it solves

Provide optional offline assistance for system administration, documentation search,
and local task automation without relying on cloud services. This supports PhantomOS's
privacy focus by keeping model inference on the local device.

## Architecture

```
User interface (phantomos-ai, Python GTK3)
         |
         v
AI controller (user process, no root)
         |
         v
Model inference backend (Ollama or similar, local process)
         |
         v
Local model files (stored in /home/phantomos/.local/share/phantomos-ai/models)
```

## Components

### phantomos-ai application

A Python GTK3 application that:
- Lists available local models
- Allows the user to load/unload a model
- Provides a chat interface for AI assistance
- Shows model status (loaded, memory usage, inference speed)
- Never executes commands automatically
- Never modifies system files without explicit user confirmation

### Model storage

Models are stored in the user's home directory under
`~/.local/share/phantomos-ai/models/`. This keeps model data in user space,
not system space, and makes it clear that model data persists only if
persistence is enabled (Phase 3).

## Safety constraints (documented)

| Constraint | Rationale |
|------------|-----------|
| AI runs as live user | Prevents privilege escalation via AI |
| No automatic command execution | Prevents unintended system changes |
| AI cannot bypass polkit/sudo | Preserves permission model |
| Models stored in user space | Clear persistence status, no system pollution |
| No cloud model downloads | Privacy by default, no external connections |
| System usable without model | AI is optional, not required for boot |

## Testing

- Test that phantomos-ai launches without a model installed
- Test that phantomos-ai launches with a model (if Ollama/model available in test environment)
- Verify no automatic command execution
- Verify AI cannot modify system files without authentication
- Verify system boots and is usable with no AI components present

## References

- Ollama: https://ollama.ai/ (local model inference)
- GGUF format: https://github.com/ggerganov/llama.cpp (CPU inference)
- Linux permissions: https://www.kernel.org/doc/html/userspace-api/permission.html
