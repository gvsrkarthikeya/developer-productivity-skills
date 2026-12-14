# Locating entry points by ecosystem

These are common places to look, not guarantees. Confirm each from the
manifest or config that references it, and prefer what the repository
actually does over this list.

## Contents

- JavaScript and TypeScript
- Python
- Java and Kotlin
- .NET
- Go
- Rust
- Cross-cutting checks

## JavaScript and TypeScript

- `package.json`: `main`, `module`, `exports`, `bin`, and `scripts` (`start`,
  `dev`, `build`) show how the project is run. Check `workspaces` for monorepos.
- **Angular**: `angular.json` build target options (such as `main` or
  `browser`) name the bootstrap file, usually `src/main.ts`. Standalone apps
  call `bootstrapApplication(...)` with an application config (providers,
  router); module-based apps call `platformBrowserDynamic().bootstrapModule(...)`.
  Then find the root component's selector in `index.html`, and the routes
  (often a routes file or a routing module).
- **React and Vite**: `index.html` references the script that calls
  `createRoot(...).render(...)`; follow it to the root component and router.
- **Next.js**: look for an `app/` or `pages/` directory and the config file.
  Routing is file-based, so the directory layout is the route map.
- **Node servers**: find where the HTTP server or framework app is created
  and where routes or middleware are registered.

## Python

- `pyproject.toml`: `[project.scripts]` and build-system entries; older
  projects use `setup.py` or `setup.cfg` entry points.
- `__main__.py`, `manage.py` (Django), and `wsgi.py` or `asgi.py`.
- Web frameworks: find where the app object is created and where routes,
  blueprints or routers are registered.

## Java and Kotlin

- **Spring Boot**: the class annotated with `@SpringBootApplication` holding
  `main`. Configuration lives in `application.properties` or
  `application.yml` and profile variants. Controllers carry the request
  mappings; follow them into services and repositories.
- Build files (`pom.xml`, `build.gradle`) show modules and the main class
  setting if any.

## .NET

- `Program.cs` and `Startup.cs`, the `*.csproj` target and SDK, and
  `appsettings*.json` for configuration (names only, not values).

## Go

- `main` packages, commonly under `cmd/<name>/`; `go.mod` for the module
  path and dependencies.

## Rust

- `src/main.rs` or `src/bin/`, `src/lib.rs` for libraries, and `[[bin]]`
  entries in `Cargo.toml`.

## Cross-cutting checks

- Container and CI files (`Dockerfile`, compose files, workflow files) show
  how the project is built and started, but only evidence for the
  environments they describe.
- READMEs describe intent; verify against source before repeating them.
- Configuration and env files: record the names a feature depends on, never
  the values.
