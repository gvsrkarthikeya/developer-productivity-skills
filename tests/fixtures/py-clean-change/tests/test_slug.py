import unittest

from textutil.slug import slugify


class SlugifyTest(unittest.TestCase):
    def test_basic(self):
        self.assertEqual(slugify("Hello, World!"), "hello-world")

    def test_accents_are_folded(self):
        self.assertEqual(slugify("Crème Brûlée"), "creme-brulee")

    def test_runs_of_symbols_become_one_hyphen(self):
        self.assertEqual(slugify("a --- b"), "a-b")

    def test_nothing_left_gives_empty_string(self):
        self.assertEqual(slugify("!!!"), "")

    def test_max_length_truncates(self):
        self.assertEqual(slugify("hello world", max_length=5), "hello")

    def test_max_length_does_not_leave_trailing_hyphen(self):
        self.assertEqual(slugify("hello world", max_length=6), "hello")

    def test_max_length_longer_than_slug_is_harmless(self):
        self.assertEqual(slugify("hi", max_length=50), "hi")

    def test_non_string_is_rejected(self):
        with self.assertRaises(TypeError):
            slugify(None)

    def test_max_length_must_be_positive(self):
        with self.assertRaises(ValueError):
            slugify("abc", max_length=0)


if __name__ == "__main__":
    unittest.main()
