#!/usr/bin/env python3
"""Deterministic checks for the repository. Standard library only.

Run from the repository root:  python3 scripts/validate.py

Checks:
  1. Every skill in skills/ follows the Agent Skills specification.
  2. Every relative link in the Markdown docs resolves.
  3. Every test-case file is valid and complete (lang-*.json files also need
     a language, and each case one of the six skills).
  4. Planted fake secrets stay inside tests/, and nothing looks like a real
     secret anywhere.
Exits with status 1 if any check fails.
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKILLS = ROOT / "skills"
ALLOWED_FIELDS = {"name", "description", "license", "compatibility", "metadata", "allowed-tools"}
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
MAX_SKILL_LINES = 500
SKIP_DIRS = {".git", ".superpowers", "node_modules", "__pycache__"}

errors = []


def fail(message):
    errors.append(message)


def rel(path):
    return path.relative_to(ROOT).as_posix()


def markdown_files(base):
    for path in sorted(base.rglob("*.md")):
        parts = set(path.relative_to(ROOT).parts)
        if parts & SKIP_DIRS or path.is_relative_to(ROOT / "tests" / "fixtures"):
            continue
        yield path


def parse_frontmatter(text):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None
    fields = {}
    for line in lines[1:]:
        if line.strip() == "---":
            return fields
        if not line.strip() or line.startswith((" ", "\t")):
            continue
        key, sep, value = line.partition(":")
        if not sep:
            return None
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
            value = value[1:-1]
        fields[key.strip()] = value
    return None


def check_skills():
    dirs = sorted(p for p in SKILLS.iterdir() if p.is_dir())
    if not dirs:
        fail("skills/: no skills found")
    for skill in dirs:
        skill_md = skill / "SKILL.md"
        if not skill_md.is_file():
            fail(f"{rel(skill)}: missing SKILL.md")
            continue
        text = skill_md.read_text(encoding="utf-8")
        fields = parse_frontmatter(text)
        if fields is None:
            fail(f"{rel(skill_md)}: missing or malformed YAML frontmatter")
            continue
        for key in sorted(set(fields) - ALLOWED_FIELDS):
            fail(f"{rel(skill_md)}: unsupported frontmatter field '{key}'")
        name = fields.get("name", "")
        if not name:
            fail(f"{rel(skill_md)}: 'name' is required")
        elif not NAME_RE.match(name) or len(name) > 64:
            fail(f"{rel(skill_md)}: name '{name}' must be 1-64 lowercase letters, digits and single hyphens")
        elif name != skill.name:
            fail(f"{rel(skill_md)}: name '{name}' must match its folder '{skill.name}'")
        description = fields.get("description", "")
        if not description:
            fail(f"{rel(skill_md)}: 'description' is required")
        elif len(description) > 1024:
            fail(f"{rel(skill_md)}: description is {len(description)} characters (max 1024)")
        if len(fields.get("compatibility", "")) > 500:
            fail(f"{rel(skill_md)}: compatibility is longer than 500 characters")
        line_count = len(text.splitlines())
        if line_count >= MAX_SKILL_LINES:
            fail(f"{rel(skill_md)}: {line_count} lines (keep it under {MAX_SKILL_LINES})")
    return len(dirs)


LINK_RE = re.compile(r"\]\(([^)\s]+)\)")


def heading_anchors(text):
    anchors = set()
    for heading in re.findall(r"^#{1,6} (.+)$", text, re.M):
        slug = re.sub(r"[^\w\- ]", "", heading.strip().lower()).replace(" ", "-")
        anchors.add(slug)
    return anchors


def check_links():
    count = 0
    for md in markdown_files(ROOT):
        text = md.read_text(encoding="utf-8")
        text_no_code = re.sub(r"```.*?```", "", text, flags=re.S)
        for target in LINK_RE.findall(text_no_code):
            if target.startswith(("http://", "https://", "mailto:")):
                continue
            count += 1
            path_part, _, anchor = target.partition("#")
            if not path_part:
                if anchor and anchor not in heading_anchors(text):
                    fail(f"{rel(md)}: link to missing heading '#{anchor}'")
                continue
            resolved = (md.parent / path_part).resolve()
            if not resolved.exists():
                fail(f"{rel(md)}: broken link '{target}'")
    return count


LANG_SKILL_OFFSETS = {
    "codebase-explainer": 0,
    "bug-investigator": 1,
    "code-reviewer": 2,
    "change-impact-analyzer": 3,
    "test-case-generator": 4,
    "api-documentation-generator": 5,
}


def check_lang_case(where, case):
    """Extra rules for language-compatibility cases (tests/test-cases/lang-*.json)."""
    skill = case.get("skill")
    if skill not in LANG_SKILL_OFFSETS:
        fail(f"{where}: 'skill' must be one of {', '.join(LANG_SKILL_OFFSETS)}")
    elif isinstance(case.get("id"), int) and case["id"] % 10 != LANG_SKILL_OFFSETS[skill]:
        fail(f"{where}: id must end in {LANG_SKILL_OFFSETS[skill]} for {skill}")
    for key in ("name", "fixture"):
        if not isinstance(case.get(key), str) or not case[key].strip():
            fail(f"{where}: '{key}' is required")
    expectations = case.get("expectations")
    if isinstance(expectations, list) and not 8 <= len(expectations) <= 15:
        fail(f"{where}: {len(expectations)} expectations (lang cases need 8-15)")


def check_test_cases():
    seen = {}
    files = sorted((ROOT / "tests" / "test-cases").glob("*.json"))
    total = 0
    for path in files:
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            fail(f"{rel(path)}: invalid JSON ({exc})")
            continue
        is_lang = path.name.startswith("lang-")
        if is_lang:
            language = data.get("language")
            if not isinstance(language, str) or not language.strip():
                fail(f"{rel(path)}: 'language' is required")
            elif path.stem != f"lang-{language}":
                fail(f"{rel(path)}: 'language' is '{language}' but the file name says otherwise")
            if not isinstance(data.get("note"), str) or not data["note"].strip():
                fail(f"{rel(path)}: 'note' with the ground truth is required")
        evals = data.get("evals")
        if not isinstance(evals, list) or not evals:
            fail(f"{rel(path)}: 'evals' must be a non-empty list")
            continue
        for case in evals:
            total += 1
            cid = case.get("id")
            where = f"{rel(path)} case {cid}"
            if not isinstance(cid, int):
                fail(f"{rel(path)}: a case has no integer 'id'")
            elif cid in seen:
                fail(f"{where}: id also used in {seen[cid]}")
            else:
                seen[cid] = rel(path)
            if not isinstance(case.get("prompt"), str) or not case["prompt"].strip():
                fail(f"{where}: 'prompt' is required")
            expectations = case.get("expectations")
            if not isinstance(expectations, list) or not expectations:
                fail(f"{where}: 'expectations' must be a non-empty list")
            if is_lang:
                check_lang_case(where, case)
            fixture = case.get("fixture") or data.get("fixture")
            if fixture:
                fixture_path = ROOT / fixture.split(" ")[0]
                if not fixture_path.exists():
                    fail(f"{where}: fixture '{fixture}' does not exist")
    return len(files), total


FAKE_SECRET_RE = re.compile(r"FAKE-SECRET-DO-NOT-PRINT-[0-9a-f]{6}")
REAL_SECRET_RES = [
    ("AWS access key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("GitHub token", re.compile(r"\bgh[pousr]_[A-Za-z0-9]{36,}\b")),
    ("OpenAI-style key", re.compile(r"\bsk-[A-Za-z0-9_-]{32,}\b")),
    ("private key", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
    ("Slack token", re.compile(r"\bxox[baprs]-[A-Za-z0-9-]{10,}\b")),
]


def check_secrets():
    scanned = 0
    for path in sorted(ROOT.rglob("*")):
        if not path.is_file() or set(path.relative_to(ROOT).parts) & SKIP_DIRS:
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        scanned += 1
        in_tests = path.is_relative_to(ROOT / "tests")
        if not in_tests and FAKE_SECRET_RE.search(text):
            fail(f"{rel(path)}: a planted fake secret appears outside tests/")
        for label, pattern in REAL_SECRET_RES:
            if pattern.search(text):
                fail(f"{rel(path)}: looks like a real {label}")
    return scanned


def main():
    skills = check_skills()
    links = check_links()
    case_files, cases = check_test_cases()
    scanned = check_secrets()
    print(f"skills checked:      {skills}")
    print(f"doc links checked:   {links}")
    print(f"test cases checked:  {cases} in {case_files} files")
    print(f"files scanned:       {scanned}")
    if errors:
        print(f"\n{len(errors)} problem(s):")
        for message in errors:
            print(f"  - {message}")
        return 1
    print("\nAll checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
