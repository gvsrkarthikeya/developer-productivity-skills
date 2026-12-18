# Finding the test framework and conventions

Read the repository before writing any test. The answer is almost always in
one of these places; cite the file that settled it.

## Where to look

- **Manifests and scripts**: `package.json` (`scripts.test`, `devDependencies`
  such as `jest`, `vitest`, `mocha`, `@angular/core` with `karma` or `jest`),
  `pyproject.toml` and `setup.cfg` (`[tool.pytest.ini_options]`), `pom.xml` and
  `build.gradle` (JUnit 4 or 5, TestNG, Mockito), `go.mod`, `Cargo.toml`,
  `*.csproj` (xUnit, NUnit, MSTest).
- **Runner config**: `jest.config.*`, `vitest.config.*`, `karma.conf.js`,
  `pytest.ini`, `conftest.py`, `tox.ini`, `.mocharc.*`, `phpunit.xml`.
- **CI**: `.github/workflows/*`, `Makefile`, other CI files show the command
  that actually runs the tests.
- **Existing tests**: the closest test to the code under test is the best
  template. Copy its imports, file name pattern, location, setup and teardown,
  and assertion style.

## What to copy from existing tests

- File naming and location (`test_x.py` next to or under `tests/`,
  `x.test.js`, `x.spec.ts`, `XTest.java` under `src/test/java`).
- Assertion style (`assert` with pytest, `self.assertEqual` with unittest,
  `expect` with Jest or Vitest, `assert.strictEqual` with `node:test`).
- How dependencies are replaced: fixtures, `monkeypatch`, `unittest.mock`,
  `jest.mock`, dependency injection, fakes in a helper file.
- How shared state is reset between tests.
- How tests are grouped (`describe` blocks, test classes) and named.

## Language defaults, only when nothing in the repository decides

Recommend, do not assume, and ask before adding a dependency:

- Node.js: the built-in `node:test` needs no install.
- Python: `unittest` needs no install; `pytest` is the common choice.
- Go: the standard `testing` package.
- Java: JUnit 5.
