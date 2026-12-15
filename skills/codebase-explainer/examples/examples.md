# Examples

Both examples use an invented, synthetic project. The files and symbols below
are illustrative only; a real answer must cite files actually read.

## Example 1: How does this Angular application start?

**Prompt:** Explain how this Angular application starts.

**Approach:** Read `package.json` and `angular.json` to confirm Angular and
find the bootstrap file. Read that file, then the root component, the
application config or root module, and the router setup. Note anything that
runs at startup, such as initializers.

**Sample answer (synthetic):**

The app starts in `src/main.ts`, which calls `bootstrapApplication(AppComponent, appConfig)`.

1. `angular.json` (`projects.shop.architect.build.options.browser`) points the
   build at `src/main.ts`. **Confirmed**
2. `src/main.ts` bootstraps `AppComponent` with `appConfig`. **Confirmed**
3. `src/app/app.config.ts` registers `provideRouter(routes)` and
   `provideHttpClient(...)`. **Confirmed**
4. `src/index.html` contains `<app-root>`, matching `AppComponent`'s selector.
   **Confirmed**
5. `src/app/app.routes.ts` lazy-loads feature routes. Which feature loads
   first depends on the URL, so the initial screen is **Unknown** from static
   reading alone.

**Not inspected:** feature modules, environment files, tests.

Want this diagram as a graphical Mermaid page you can open in a browser?

## Example 2: How does dashboard data reach the UI?

**Prompt:** Trace how dashboard data reaches the UI.

**Approach:** Find the dashboard component and its template, follow the data
it consumes to the service it injects, find the HTTP call and its URL, and
follow response handling back to the template. Check tests for the service.

**Sample answer (synthetic):**

1. `DashboardComponent` (`src/app/dashboard/dashboard.component.ts`) calls
   `stats.load()` on init. **Confirmed**
2. `StatsService.load()` (`src/app/dashboard/stats.service.ts`) issues
   `GET` to `${environment.apiUrl}/stats`. **Confirmed**
3. The response is mapped to `StatsSummary` and stored in a signal the
   template reads. **Confirmed**
4. `environment.apiUrl` is defined per build config; the production value is
   not in the inspected files. **Unknown**
5. An HTTP interceptor in `app.config.ts` appears to add an auth header.
   **Inferred** from its name; its body was not read.

**Not inspected:** the backend implementing `/stats`, error handling in the
interceptor.

Want this diagram as a graphical Mermaid page you can open in a browser?

**Diagram for this example:** see the worked diagram in
[../references/diagrams.md](../references/diagrams.md). Every answer includes
one like it, with every arrow numbered and explained in a key, and dotted lines
for anything not confirmed. Every answer also ends with the question above.
