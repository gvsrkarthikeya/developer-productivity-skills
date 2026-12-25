# Documenting a library API

A library API is called in-process: C or C++ headers, a package's exported
modules, classes and functions, a crate's `pub` items. Its readers need to know
what each call promises, not how it happens to work today. So separate what
the library states from what you saw in its implementation, and say "not
stated" where it is silent.

## Contents

- Find the public surface
- Labels
- What to document for each entry
- General language rules are not the library's promise
- Output shape

## Find the public surface

- Public headers (often under `include/`), the package's entry module and its
  exports (`__all__`, `export`, `pub`, `public`, `open`), and module maps.
- Doc comments in the headers or sources, a README or docs folder, and the
  tests and examples, which show intended use.
- Leave out internal headers and private or `internal` items unless the user
  asks; say that you did.

## Labels

Give every promise about behaviour one of these, and cite the file and line:

- **Stated**: the signature, a doc comment or the library's docs say it.
- **Implementation only**: you saw it in the source, but nothing public
  promises it, so it can change without notice. Say so in the text.
- **Not stated**: the header and docs are silent. Write "not stated"; do not
  fill the gap.

The HTTP labels (Framework default, Depends on configuration, Unknown) still
apply where they fit.

## What to document for each entry

- **Signature**: exactly as declared, with `const`, `noexcept`, `static`,
  default arguments, overloads, template or generic parameters, and the
  header or module to include.
- **Parameters**: meaning, type, units, valid range, whether null or empty is
  allowed, and whether it is input, output or both.
- **Returns**: the value and what it means, including special values (null, an
  empty result, `-1`, an end iterator).
- **Error conventions**: how failure is reported: return codes, a sentinel
  value, `errno`, an out-parameter, exceptions (which ones), `Result` or
  `Optional`, `throws`. Say whether the state is unchanged after a failure only
  if that is stated.
- **Ownership**: who frees a returned pointer or handle, and with which
  function; whether the call takes ownership of an argument or only borrows
  it. A smart pointer or an owned return type states ownership through the
  signature.
- **Lifetime and invalidation**: how long a returned pointer, reference, view,
  span or iterator stays valid, and which calls invalidate it.
- **Thread safety**: whether calls on one object, or on different objects, may
  run concurrently. `const` on a method is not a thread-safety promise.

## General language rules are not the library's promise

A rule of the language or its standard library describes that type, not this
API. For example, a function `const char *parser_error(const parser *p)`
returns a pointer, and the C language says nothing about how long the text it
points at stays valid. If the header is silent, write "Lifetime: not stated;
ownership: not stated". You may add what the source shows, labelled
Implementation only, for example: "the pointer refers to a buffer inside the
parser that the next `parser_feed` call overwrites, and that `parser_free`
releases". Never present it as a guarantee. The same holds for a
`std::string_view` into an object, a borrowed slice in Rust whose lifetime the
signature ties to `&self` but whose contents the docs do not describe, or a
Python `memoryview` over an internal buffer.

## Output shape

1. **Overview**: the headers or modules, the language and standard, how to
   include and link it (the build target), and the sources you read.
2. **Types**: each public type, with its members and invariants.
3. **Functions and methods**: grouped by type or module, each with the items
   above. Show a short usage snippet that uses only documented calls.
4. **Ownership, lifetime and thread safety**: a summary table with the label
   for each entry, so the gaps are visible.
5. **Differences from existing docs**, with file references.
6. **Not stated and not checked**: what the header and docs leave open, and
   what you could not inspect.
