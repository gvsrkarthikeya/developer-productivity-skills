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
- C and C++
- PHP
- Swift
- Ruby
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
- **Gradle Kotlin DSL**: `settings.gradle.kts` names the root project and the
  included modules (`include(...)`); `build.gradle.kts` lists the plugins
  (`application`, `kotlin("jvm")`, serialization plugins), the toolchain and
  `application { mainClass.set(...) }`. A top-level `main` in `App.kt`
  compiles to the class `AppKt`. Note whether a Gradle wrapper (`gradlew`,
  `gradle/wrapper/`) is committed.
- **Ktor**: `embeddedServer(...)` in `main`, or `EngineMain` with an
  `application.conf`, starts the server; `install(...)` adds plugins such as
  content negotiation and status pages, and `routing { }` blocks register the
  routes.

## .NET

- `Program.cs` and `Startup.cs`, the `*.csproj` target and SDK, and
  `appsettings*.json` for configuration (names only, not values).
- A `.sln` file lists the projects; each `*.csproj` gives `OutputType`,
  `TargetFramework`, the SDK (`Microsoft.NET.Sdk.Web` for a web app) and
  `ProjectReference` links, which show how app and test projects connect.
- Routes come from minimal APIs (`app.MapGet`, `app.MapGroup`) or controller
  attributes (`[Route]`, `[HttpGet]`); services are registered on
  `builder.Services`, and error handling on `app.UseExceptionHandler` or
  middleware.

## Go

- `main` packages, commonly under `cmd/<name>/`; `go.mod` for the module
  path and dependencies.
- Routes are registered with `http.HandleFunc`, `mux.Handle` or
  `mux.HandleFunc` on a `ServeMux`; since Go 1.22 a pattern can carry the
  method, as in `"GET /items/{id}"`. Router libraries (chi, gorilla/mux, gin,
  echo) register them with calls such as `r.Get(...)` or `r.Route(...)`, and
  wrap handlers in middleware.

## Rust

- `src/main.rs` or `src/bin/`, `src/lib.rs` for libraries, and `[[bin]]`
  entries in `Cargo.toml`.

## C and C++

- `CMakeLists.txt`: `add_executable` and `add_library` name the targets and
  their sources, `target_link_libraries` and `target_include_directories`
  show how they connect, and `enable_testing` with `add_test` names the test
  programs. Follow `add_subdirectory` into nested lists.
- `Makefile`: the first target is the default; read the targets and their
  prerequisites to see which sources build which program.
- The entry point is the `main` function of the program target. Public
  headers, often under `include/`, are the library's interface.

## PHP

- `composer.json`: `autoload` (`psr-4` namespace to directory), `require`,
  `scripts` and `bin`. `composer.lock` pins versions.
- A front controller, often `public/index.php`, creates the app. Routes are
  registered in route files (`routes/*.php` in Laravel), attributes or
  config (Symfony `#[Route]`, `config/routes`), or calls such as
  `$app->get(...)` (Slim); middleware is added on the app or the route group.

## Swift

- `Package.swift`: `products`, `targets` (`executableTarget`, `target`,
  `testTarget`) and their dependencies. `Package.resolved` pins versions.
- The entry point is a type marked `@main` or a `main.swift` file in the
  executable target.
- **Vapor**: a configure function sets up middleware and services, and routes
  are registered with `app.get(...)`, route groups or a `RouteCollection`'s
  `boot` method.

## Ruby

- `Gemfile` lists the gems and `Gemfile.lock` pins them; a `.gemspec` marks a
  gem.
- `config.ru` is the Rack entry point: `run` names the app and `use` adds
  middleware. `Rakefile` tasks often run the tests.
- **Sinatra**: a class that subclasses `Sinatra::Base` declares routes with
  `get '/path' do`, `post` and so on, and `before` filters often do auth.
- **Rails**: `config/routes.rb` is the route map; controllers are under
  `app/controllers/`.

## Cross-cutting checks

- Routes are often registered outside the main app class or file. Follow
  every inclusion or registration mechanism the framework offers before you
  call the route list complete: Flask blueprints, FastAPI and Express routers,
  Sinatra extensions, Rails engines, Spring component scanning, and plugins
  or modules loaded from configuration. Say which mechanisms you checked.
- Container and CI files (`Dockerfile`, compose files, workflow files) show
  how the project is built and started, but only evidence for the
  environments they describe.
- READMEs describe intent; verify against source before repeating them.
- Lockfiles show whether dependency versions are pinned; report whether one
  is committed.
- Configuration and env files: record the names a feature depends on, never
  the values.
